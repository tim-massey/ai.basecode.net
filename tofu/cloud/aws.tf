data "aws_caller_identity" "current" {}

# The gateway's only AWS identity: it can invoke Anthropic models on Bedrock
# (via cross-region inference profiles) and nothing else.
resource "aws_iam_user" "bifrost" {
  name = "aigw-bifrost"
}

data "aws_iam_policy_document" "bedrock_invoke" {
  statement {
    sid = "InvokeAnthropicModels"
    actions = [
      "bedrock:InvokeModel",
      "bedrock:InvokeModelWithResponseStream",
    ]
    resources = [
      "arn:aws:bedrock:*::foundation-model/anthropic.*",
      "arn:aws:bedrock:*:${data.aws_caller_identity.current.account_id}:inference-profile/*anthropic.*",
    ]
  }
}

resource "aws_iam_user_policy" "bifrost_bedrock" {
  name   = "bedrock-invoke-anthropic"
  user   = aws_iam_user.bifrost.name
  policy = data.aws_iam_policy_document.bedrock_invoke.json
}

# Rotate by tainting/replacing this resource, then redeploying the gateway.
resource "aws_iam_access_key" "bifrost" {
  user = aws_iam_user.bifrost.name
}

resource "aws_budgets_budget" "monthly" {
  name         = "aigw-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.aws_monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = [50, 90, 100]
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [var.budget_alert_email]
    }
  }
}
