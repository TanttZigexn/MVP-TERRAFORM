resource "google_service_account" "api_vm" {
  account_id   = substr(replace("${var.app_name}-${var.environment}-api-vm", "_", "-"), 0, 30)
  display_name = "THE_S API VM (${var.environment})"
  project      = var.project_id
}

resource "google_artifact_registry_repository_iam_member" "vm_pull" {
  count = var.artifact_registry_repository_id != "" ? 1 : 0

  project    = var.project_id
  location   = var.region
  repository = var.artifact_registry_repository_id
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${google_service_account.api_vm.email}"
}

resource "google_compute_instance" "api" {
  name         = "${var.name_prefix}-gce-api"
  machine_type = var.machine_type
  zone         = var.zone
  project      = var.project_id

  tags = concat(var.network_tags, ["http-server", "iap-ssh"])

  boot_disk {
    initialize_params {
      image = var.boot_image
      size  = var.boot_disk_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = var.subnetwork_self_link
    access_config {
      # Ephemeral public IP
    }
  }

  service_account {
    email  = google_service_account.api_vm.email
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  metadata_startup_script = templatefile("${path.module}/startup.sh.tpl", {
    region             = var.region
    project_id         = var.project_id
    db_name            = var.db_name
    db_username        = var.db_username
    db_password        = var.db_password
    vpc_connector_cidr = var.vpc_connector_cidr
  })

  scheduling {
    preemptible       = var.preemptible
    automatic_restart = !var.preemptible
  }

  labels = var.labels

  deletion_protection       = var.deletion_protection
  allow_stopping_for_update = true

  lifecycle {
    ignore_changes = [
      metadata["ssh-keys"],
      metadata_startup_script,
    ]
  }
}
