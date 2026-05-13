resource "google_cloudbuild_trigger" "api" {
  name        = var.api_trigger_name
  project     = var.project_id
  location    = var.region
  description = "staging"

  github {
    owner = var.api_repo_owner
    name  = var.api_repo_name

    push {
      branch = var.api_branch_pattern
    }
  }

  filename        = var.api_build_config
  service_account = var.service_account_id

  substitutions = var.api_substitutions
}

resource "google_cloudbuild_trigger" "fe" {
  name        = var.fe_trigger_name
  project     = var.project_id
  location    = var.region
  description = "staging"

  github {
    owner = var.fe_repo_owner
    name  = var.fe_repo_name

    push {
      branch = var.fe_branch_pattern
    }
  }

  filename        = var.fe_build_config
  service_account = var.service_account_id

  substitutions = var.fe_substitutions
}
