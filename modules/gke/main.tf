# ── Service Account for GKE nodes ─────────────────────────────────────
resource "google_service_account" "gke_nodes" {
  account_id   = substr("${var.name_prefix}-gke-node", 0, 30)
  display_name = "${var.name_prefix} GKE Node Pool SA"
  project      = var.project_id
}

resource "google_project_iam_member" "gke_node_roles" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/artifactregistry.reader",
    "roles/storage.objectViewer",
  ])
  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

# ── GKE Subnet with secondary ranges ─────────────────────────────────
resource "google_compute_subnetwork" "gke" {
  name                     = "${var.name_prefix}-gke-subnet"
  project                  = var.project_id
  region                   = var.region
  network                  = var.network_id
  ip_cidr_range            = var.gke_subnet_cidr
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "${var.name_prefix}-pods"
    ip_cidr_range = var.pods_cidr
  }

  secondary_ip_range {
    range_name    = "${var.name_prefix}-services"
    ip_cidr_range = var.services_cidr
  }
}

# ── GKE Cluster ───────────────────────────────────────────────────────
resource "google_container_cluster" "primary" {
  name     = "${var.name_prefix}-gke"
  location = var.zone
  project  = var.project_id

  network    = var.network_id
  subnetwork = google_compute_subnetwork.gke.self_link

  remove_default_node_pool = true
  initial_node_count       = 1

  ip_allocation_policy {
    cluster_secondary_range_name  = google_compute_subnetwork.gke.secondary_ip_range[0].range_name
    services_secondary_range_name = google_compute_subnetwork.gke.secondary_ip_range[1].range_name
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  deletion_protection = var.deletion_protection
}

# ── Node Pool (autoscaling min=0) ─────────────────────────────────────
resource "google_container_node_pool" "primary" {
  name     = "${var.name_prefix}-node-pool"
  location = var.zone
  cluster  = google_container_cluster.primary.name
  project  = var.project_id

  autoscaling {
    min_node_count = var.min_node_count
    max_node_count = var.max_node_count
  }

  node_config {
    machine_type    = var.machine_type
    disk_size_gb    = var.disk_size_gb
    service_account = google_service_account.gke_nodes.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    labels          = var.labels

    metadata = {
      disable-legacy-endpoints = "true"
    }
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

# ── Firewall: GKE pods → VM (MySQL + Redis) ──────────────────────────
resource "google_compute_firewall" "gke_pods_to_vm" {
  name    = "${var.name_prefix}-gke-to-vm"
  network = var.network_id
  project = var.project_id

  allow {
    protocol = "tcp"
    ports    = ["3306", "6379"]
  }

  source_ranges = [var.pods_cidr]
  target_tags   = var.vm_target_tags
}
