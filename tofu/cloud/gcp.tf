resource "google_project" "aigw" {
  name            = "aigw"
  project_id      = var.gcp_project_id
  org_id          = var.gcp_org_id
  billing_account = var.gcp_billing_account
  deletion_policy = "PREVENT"
}

resource "google_project_service" "apis" {
  for_each = toset([
    "aiplatform.googleapis.com",
    "iam.googleapis.com",
    "orgpolicy.googleapis.com",
    "billingbudgets.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "monitoring.googleapis.com",
  ])
  project            = google_project.aigw.project_id
  service            = each.value
  disable_on_destroy = false
}

# The organization blocks service-account keys by default. Allow them in this
# project only; every other project keeps the org default.
resource "google_org_policy_policy" "allow_sa_keys" {
  provider = google.in_project
  for_each = toset([
    "iam.managed.disableServiceAccountKeyCreation",
    "iam.disableServiceAccountKeyCreation",
  ])
  name   = "projects/${google_project.aigw.project_id}/policies/${each.value}"
  parent = "projects/${google_project.aigw.project_id}"

  spec {
    rules {
      enforce = "FALSE"
    }
  }

  depends_on = [google_project_service.apis]
}

resource "google_service_account" "bifrost" {
  project      = google_project.aigw.project_id
  account_id   = "bifrost"
  display_name = "Bifrost gateway (Vertex AI)"
  depends_on   = [google_project_service.apis]
}

resource "google_project_iam_member" "bifrost_vertex" {
  project = google_project.aigw.project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.bifrost.email}"
}

# Org policy changes take a minute or two to propagate. If key creation fails
# with a policy error on the first apply, wait and apply again.
# Rotate by replacing this resource, then redeploying the gateway.
resource "google_service_account_key" "bifrost" {
  service_account_id = google_service_account.bifrost.name
  depends_on         = [google_org_policy_policy.allow_sa_keys]
}

resource "google_billing_budget" "monthly" {
  provider        = google.in_project
  billing_account = var.gcp_billing_account
  display_name    = "aigw-monthly"

  budget_filter {
    projects = ["projects/${google_project.aigw.number}"]
  }

  amount {
    # No currency_code: it must match the billing account's (AUD), and
    # leaving it out uses that.
    specified_amount {
      units = tostring(var.gcp_monthly_budget)
    }
  }

  threshold_rules {
    threshold_percent = 0.5
  }
  threshold_rules {
    threshold_percent = 0.9
  }
  threshold_rules {
    threshold_percent = 1.0
  }

  all_updates_rule {
    monitoring_notification_channels = [google_monitoring_notification_channel.budget_email.id]
    disable_default_iam_recipients   = false
  }

  depends_on = [google_project_service.apis]
}

resource "google_monitoring_notification_channel" "budget_email" {
  project      = google_project.aigw.project_id
  display_name = "aigw budget alerts"
  type         = "email"
  labels = {
    email_address = var.budget_alert_email
  }
  depends_on = [google_project_service.apis]
}
