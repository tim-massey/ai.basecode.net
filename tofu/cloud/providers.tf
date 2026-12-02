# Runs with your own short-lived admin credentials (aws login,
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

# Org Policy and Budgets API calls must be billed to a quota project with those
# APIs enabled. Use the aigw project rather than whatever ADC defaults to.
# (Not the default provider: the project doesn't exist until it creates it.)
provider "google" {
  alias                 = "in_project"
  billing_project       = var.gcp_project_id
  user_project_override = true
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}
