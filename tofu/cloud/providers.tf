# Runs with your own short-lived admin credentials (aws sso login,
# gcloud auth application-default login); only the outputs are long-lived.
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      ManagedBy = "opentofu"
      Repo      = "aigw"
    }
  }
}

provider "google" {}

# Budgets API calls must be billed to a quota project.
provider "google" {
  alias                 = "billing"
  billing_project       = var.gcp_project_id
  user_project_override = true
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}
