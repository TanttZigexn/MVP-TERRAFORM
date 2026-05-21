resource "google_cloud_run_v2_service" "api" {
  name                = var.api_service_name
  location            = var.region
  project             = var.project_id
  deletion_protection = false

  template {
    scaling {
      max_instance_count = var.api_max_instances
    }

    vpc_access {
      connector = var.vpc_connector_id
      egress    = "PRIVATE_RANGES_ONLY"
    }

    containers {
      image = var.api_image

      ports {
        container_port = var.api_port
      }

      resources {
        limits = {
          memory = var.api_memory
          cpu    = "1000m"
        }
      }

      dynamic "env" {
        for_each = var.api_env_vars
        content {
          name  = env.key
          value = env.value
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].containers[0].image,
      template[0].containers[0].env,
      template[0].containers[0].command,
      template[0].containers[0].ports,
      template[0].containers[0].name,
      template[0].revision,
      template[0].scaling,
      template[0].vpc_access,
      scaling,
      client,
      client_version,
    ]
  }
}

resource "google_cloud_run_v2_service_iam_member" "api_public" {
  name     = google_cloud_run_v2_service.api.name
  location = var.region
  project  = var.project_id
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_cloud_run_v2_service" "fe" {
  name                = var.fe_service_name
  location            = var.region
  project             = var.project_id
  deletion_protection = false

  template {
    scaling {
      max_instance_count = var.fe_max_instances
    }

    containers {
      image = var.fe_image

      ports {
        container_port = var.fe_port
      }

      resources {
        limits = {
          memory = var.fe_memory
          cpu    = "1000m"
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].containers[0].image,
      template[0].containers[0].env,
      template[0].containers[0].command,
      template[0].containers[0].ports,
      template[0].containers[0].name,
      template[0].revision,
      template[0].scaling,
      scaling,
      client,
      client_version,
    ]
  }
}

resource "google_cloud_run_v2_service_iam_member" "fe_public" {
  name     = google_cloud_run_v2_service.fe.name
  location = var.region
  project  = var.project_id
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_cloud_run_v2_job" "migrate" {
  name                = var.migrate_job_name
  location            = var.region
  project             = var.project_id
  deletion_protection = false

  template {
    template {
      vpc_access {
        connector = var.vpc_connector_id
        egress    = "PRIVATE_RANGES_ONLY"
      }

      containers {
        image = var.api_image

        resources {
          limits = {
            memory = var.api_memory
            cpu    = "1000m"
          }
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].template[0].containers[0].image,
      template[0].template[0].containers[0].env,
      template[0].template[0].containers[0].command,
      template[0].template[0].vpc_access,
      client,
      client_version,
    ]
  }
}
