#!/usr/bin/env bash
# Get Bedrock models ready to use: accept each model's Marketplace agreement and
# request its inference quotas (new Claude models start at 0 tokens per minute).
#
#   bedrock-access.sh status  <model-id>...   show agreement, quotas and open requests
#   bedrock-access.sh request <model-id>...   accept agreements, request quotas
#
# Model ids are base ids, e.g. anthropic.claude-haiku-5-5 (no global./au. prefix).
# Safe to rerun: it skips agreements already accepted, quotas already high enough
# and quotas with a request still open.
#
# Environment:
#   AWS_PROFILE     admin profile (needs aws-marketplace:Subscribe and
#                   servicequotas:RequestServiceQuotaIncrease). Default: root
#   AWS_REGION      default: ap-southeast-2
#   BEDROCK_SCOPE   which inference profiles the quotas are for: global, geo or
#                   both. Default: global, which is what the Model Aliases use
#   BEDROCK_TPM     tokens per minute to request. Default: 500000
#   BEDROCK_RPM     requests per minute, for models that have that quota. Default: 200
set -euo pipefail

: "${AWS_PROFILE:=root}" "${AWS_REGION:=ap-southeast-2}"
: "${BEDROCK_SCOPE:=global}" "${BEDROCK_TPM:=500000}" "${BEDROCK_RPM:=200}"
export AWS_PROFILE AWS_REGION
# An API key in the shell overrides AWS_PROFILE for Bedrock calls; this needs the admin.
unset AWS_BEARER_TOKEN_BEDROCK

usage() { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
[[ $# -ge 2 ]] || usage
cmd=$1; shift
[[ $cmd == status || $cmd == request ]] || usage

case $BEDROCK_SCOPE in
  global) prefixes=("Global cross-region") ;;
  geo)    prefixes=("Cross-region") ;;
  both)   prefixes=("Global cross-region" "Cross-region") ;;
  *) echo "BEDROCK_SCOPE must be global, geo or both" >&2; exit 2 ;;
esac

# All Bedrock quotas, once (QuotaName, QuotaCode, Value as tab-separated lines).
quotas=$(aws service-quotas list-service-quotas --service-code bedrock \
  --query 'Quotas[].[QuotaName,QuotaCode,Value]' --output text)
# AWS defaults (QuotaCode, Value). An account can sit below them (new accounts often
# get 0), and Service Quotas only accepts requests above the default.
defaults=$(aws service-quotas list-aws-default-service-quotas --service-code bedrock \
  --query 'Quotas[].[QuotaCode,Value]' --output text)
below_default=()
# Requests still open (quota codes).
open=$(aws service-quotas list-requested-service-quota-change-history --service-code bedrock \
  --query 'RequestedQuotas[?contains([`PENDING`,`CASE_OPENED`],Status)].QuotaCode' --output text | tr '\t' ' ')

agreement() {
  local id=$1 status tok
  status=$(aws bedrock get-foundation-model-availability --model-id "$id" \
    --query agreementAvailability.status --output text)
  if [[ $status == AVAILABLE || $cmd == status ]]; then
    echo "  agreement: $status"
    return
  fi
  tok=$(aws bedrock list-foundation-model-agreement-offers --model-id "$id" \
    --query 'offers[0].offerToken' --output text)
  aws bedrock create-foundation-model-agreement --model-id "$id" --offer-token "$tok" >/dev/null
  echo "  agreement: was $status, accepted (takes a few minutes to become AVAILABLE)"
}

quota() {
  local name=$1 want=$2 code value default err line
  # Some quota names add a version to the display name, e.g. "Claude Opus 4.6 V1".
  IFS=$'\t' read -r name code value < <(awk -F'\t' -v n="$name" \
    '$1 == n || index($1, n " V") == 1 { print; exit }' <<<"$quotas") || true
  [[ -n $code ]] || return 1 # this model has no such quota
  value=$(printf '%.0f' "$value")
  default=$(awk -F'\t' -v c="$code" '$1 == c { print $2; exit }' <<<"$defaults")
  default=$(printf '%.0f' "${default:-0}")
  line="  $value  $name ($code)"
  (( value < default )) && line+=", AWS default $default"
  # Note: errexit is off in here (callers use ||), so check every command explicitly.
  if [[ " $open " == *" $code "* ]]; then
    echo "$line: request open"
  elif [[ $cmd == status ]] || (( value >= want )); then
    echo "$line"
  elif (( want <= default )); then
    # Service Quotas refuses this; only AWS Support can lift an account to its default.
    below_default+=("$name ($code): applied $value, AWS default $default")
    echo "$line: below the AWS default, needs a support case (see below)"
  elif err=$(aws service-quotas request-service-quota-increase --service-code bedrock \
      --quota-code "$code" --desired-value "$want" 2>&1 >/dev/null); then
    echo "$line: requested $want"
  else
    echo "$line: request failed: $err" >&2
  fi
}

for id in "$@"; do
  # Quota names use the model's display name, e.g. "Anthropic Claude Haiku 5.5".
  read -r provider model < <(aws bedrock get-foundation-model --model-identifier "$id" \
    --query 'modelDetails.[providerName,modelName]' --output text)
  echo "$id ($provider $model)"
  agreement "$id"
  for p in "${prefixes[@]}"; do
    quota "$p model inference tokens per minute for $provider $model" "$BEDROCK_TPM" ||
      echo "  no '$p' tokens-per-minute quota found for $provider $model; check the Service Quotas console" >&2
    # Newer models have no requests-per-minute quota.
    quota "$p model inference requests per minute for $provider $model" "$BEDROCK_RPM" || true
  done
done

if [[ $cmd == request ]]; then
  echo
  echo "Requests go to AWS Support; replies arrive under Support Center > Your support cases."
  echo "A closed case is not an approval: rerun 'status' and look for a value above 0."
fi

if (( ${#below_default[@]} )); then
  echo
  echo "These quotas are below the AWS default, and Service Quotas only accepts requests"
  echo "above the default. Open a case in Support Center (Create case > Service limit"
  echo "increase > Amazon Bedrock, region $AWS_REGION) saying something like:"
  echo
  echo "  Our account's Bedrock quotas for these models are set below the AWS defaults"
  echo "  (at 0), so we cannot invoke them through global cross-region inference. Please"
  echo "  raise them to at least $BEDROCK_TPM tokens per minute:"
  printf '    - %s\n' "${below_default[@]}"
fi
