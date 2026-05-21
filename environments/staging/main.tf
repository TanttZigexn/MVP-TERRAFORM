data "google_project" "current" {
  project_id = var.project_id
}

locals {
  name_prefix = "${var.app_name}-${var.environment}"
  labels = {
    app        = var.app_name
    env        = var.environment
    managed_by = "terraform"
  }

  vm_sa_email = module.compute_engine.vm_service_account_email
  vm_sa_id    = "projects/${var.project_id}/serviceAccounts/${local.vm_sa_email}"

  enabled_apis = toset([
    "compute.googleapis.com",
    "artifactregistry.googleapis.com",
    "iap.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "cloudbuild.googleapis.com",
    "secretmanager.googleapis.com",
    "run.googleapis.com",
    "vpcaccess.googleapis.com",
    "container.googleapis.com",
  ])
}

resource "google_project_service" "enabled" {
  for_each = var.manage_google_project_services ? local.enabled_apis : toset([])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# ── Networking ────────────────────────────────────────────────────────
module "networking" {
  source = "../../modules/networking"

  name_prefix         = local.name_prefix
  region              = var.region
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr

  create_vpc_connector        = true
  vpc_connector_cidr          = var.vpc_connector_cidr
  vpc_connector_min_instances = 2
  vpc_connector_max_instances = 3
}

# ── Firewall ──────────────────────────────────────────────────────────
module "firewall" {
  source = "../../modules/firewall"

  name_prefix         = local.name_prefix
  network_self_link   = module.networking.network_self_link
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  web_target_tags     = var.web_target_tags
  ssh_target_tags     = var.ssh_target_tags
  vpc_connector_cidr  = var.vpc_connector_cidr
  vm_target_tags      = var.web_target_tags

  depends_on = [module.networking]
}

# ── Artifact Registry ─────────────────────────────────────────────────
module "artifact_registry" {
  source = "../../modules/artifact_registry"

  project_id    = var.project_id
  region        = var.region
  repository_id = var.artifact_repository_id
  description   = "THE S staging container images"
  labels        = local.labels
}

# ── Compute Engine (VM: MySQL + Redis + Sidekiq) ─────────────────────
module "compute_engine" {
  source = "../../modules/compute_engine"

  project_id                      = var.project_id
  region                          = var.region
  zone                            = var.zone
  name_prefix                     = local.name_prefix
  app_name                        = var.app_name
  environment                     = var.environment
  machine_type                    = var.machine_type
  preemptible                     = var.preemptible
  boot_disk_gb                    = var.boot_disk_gb
  subnetwork_self_link            = module.networking.public_subnet_self_link
  artifact_registry_repository_id = module.artifact_registry.repository_id
  network_tags                    = var.extra_vm_tags
  labels                          = local.labels
  deletion_protection             = var.deletion_protection
  db_name                         = var.db_name
  db_username                     = var.db_username
  db_password                     = var.db_password
  vpc_connector_cidr              = var.vpc_connector_cidr

  depends_on = [
    module.networking,
    module.firewall,
    module.artifact_registry,
  ]
}

# ── Cloud Run (API + FE) ─────────────────────────────────────────────
module "cloud_run" {
  source = "../../modules/cloud_run"

  project_id       = var.project_id
  region           = var.region
  api_service_name = "the-s-api-staging"
  fe_service_name  = "the-s-fe-staging"
  migrate_job_name = "the-s-api-migrate"
  vpc_connector_id = module.networking.vpc_connector_id
  api_memory       = "512Mi"
  fe_memory        = "512Mi"

  depends_on = [
    module.networking,
    google_project_service.enabled,
  ]
}

# ── Cloud Build Triggers ──────────────────────────────────────────────
module "cloud_build" {
  source = "../../modules/cloud_build"

  project_id         = var.project_id
  api_repo_owner     = var.github_owner
  api_repo_name      = var.api_repo_name
  fe_repo_owner      = var.github_owner
  fe_repo_name       = var.fe_repo_name
  api_branch_pattern = var.api_branch_pattern
  fe_branch_pattern  = var.fe_branch_pattern
  service_account_id = local.vm_sa_id
  api_substitutions  = var.api_substitutions
  fe_substitutions   = var.fe_substitutions

  depends_on = [
    module.compute_engine,
    google_project_service.enabled,
  ]
}

# ── Monitoring ────────────────────────────────────────────────────────
module "monitoring" {
  source = "../../modules/monitoring"

  project_id  = var.project_id
  name_prefix = local.name_prefix
  alert_email = var.alert_email
}

# ── Storage (GCS Buckets) ─────────────────────────────────────────────
module "storage" {
  source = "../../modules/storage"

  project_id = var.project_id
  region     = var.region
  buckets    = var.gcs_buckets
  labels     = local.labels
}

# ── Media Service Account ─────────────────────────────────────────────
resource "google_service_account" "api_media" {
  account_id   = "api-media"
  display_name = "API Media Storage SA"
  project      = var.project_id
}

resource "google_project_iam_member" "api_media" {
  project = var.project_id
  role    = "roles/storage.objectAdmin"
  member  = "serviceAccount:${google_service_account.api_media.email}"
}

# ── GKE ──────────────────────────────────────────────────────────────
module "gke" {
  source = "../../modules/gke"

  project_id      = var.project_id
  region          = var.region
  zone            = var.zone
  name_prefix     = local.name_prefix
  network_id      = module.networking.network_id
  gke_subnet_cidr = var.gke_subnet_cidr
  pods_cidr       = var.gke_pods_cidr
  services_cidr   = var.gke_services_cidr
  machine_type    = var.gke_machine_type
  min_node_count  = var.gke_min_node_count
  max_node_count  = var.gke_max_node_count
  disk_size_gb    = var.gke_disk_size_gb
  labels          = local.labels
  vm_target_tags  = var.web_target_tags

  deletion_protection = var.deletion_protection

  depends_on = [
    module.networking,
    google_project_service.enabled,
  ]
}

# ── NGINX Ingress Controller (Helm) ───────────────────────────────────
resource "helm_release" "ingress_nginx" {
  name             = "ingress-nginx"
  repository       = "https://kubernetes.github.io/ingress-nginx"
  chart            = "ingress-nginx"
  namespace        = "ingress-nginx"
  create_namespace = true

  set {
    name  = "controller.replicaCount"
    value = "1"
  }

  depends_on = [module.gke]
}

# ── K8s Workload (App + NGINX sidecar + Worker + Ingress) ────────────
module "k8s_workload" {
  source = "../../modules/k8s_workload"

  namespace        = var.k8s_namespace
  create_namespace = true
  app_name         = "${var.app_name}-api"
  app_image        = var.k8s_app_image
  app_command      = var.k8s_app_command
  app_port         = 3000
  app_replicas     = var.k8s_app_replicas
  worker_replicas  = var.k8s_worker_replicas
  worker_command   = var.k8s_worker_command
  configmap_data   = var.k8s_configmap_data
  ingress_enabled  = true
  ingress_host     = var.k8s_ingress_host
  labels           = local.labels

  depends_on = [module.gke, helm_release.ingress_nginx]
}

# ── IAM: VM Service Account (used by Cloud Build triggers) ───────────
locals {
  vm_sa_roles = toset([
    "roles/run.admin",
    "roles/iam.serviceAccountUser",
    "roles/logging.logWriter",
    "roles/artifactregistry.writer",
    "roles/cloudbuild.builds.builder",
    "roles/compute.instanceAdmin.v1",
    "roles/compute.osLogin",
    "roles/iap.tunnelResourceAccessor",
    "roles/storage.admin",
  ])
}

resource "google_project_iam_member" "vm_sa" {
  for_each = local.vm_sa_roles
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${local.vm_sa_email}"
}
