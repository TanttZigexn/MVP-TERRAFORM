variable "project_id" {
  type        = string
  description = "GCP project id"
}

variable "manage_google_project_services" {
  type    = bool
  default = true
}

variable "region" {
  type    = string
  default = "asia-southeast1"
}

variable "zone" {
  type    = string
  default = "asia-southeast1-a"
}

variable "app_name" {
  type    = string
  default = "the-s"
}

variable "environment" {
  type    = string
  default = "staging"
}

# ── Network CIDRs ────────────────────────────────────────────────────
variable "public_subnet_cidr" {
  type    = string
  default = "10.10.1.0/24"
}

variable "private_subnet_cidr" {
  type    = string
  default = "10.10.2.0/24"
}

variable "vpc_connector_cidr" {
  type    = string
  default = "10.8.0.0/28"
}

# ── Artifact Registry ─────────────────────────────────────────────────
variable "artifact_repository_id" {
  type    = string
  default = "the-s-api-staging"
}

# ── Compute Engine (VM) ──────────────────────────────────────────────
variable "machine_type" {
  type    = string
  default = "e2-small"
}

variable "preemptible" {
  type    = bool
  default = false
}

variable "boot_disk_gb" {
  type    = number
  default = 30
}

variable "deletion_protection" {
  type    = bool
  default = false
}

# ── Database (MySQL on VM) ────────────────────────────────────────────
variable "db_name" {
  type    = string
  default = "api_staging"
}

variable "db_username" {
  type    = string
  default = "the_s_user"
}

variable "db_password" {
  type      = string
  sensitive = true
}

# ── Firewall tags ─────────────────────────────────────────────────────
variable "web_target_tags" {
  type    = list(string)
  default = ["http-server"]
}

variable "ssh_target_tags" {
  type    = list(string)
  default = ["iap-ssh"]
}

variable "extra_vm_tags" {
  type    = list(string)
  default = []
}

# ── Cloud Build / GitHub ──────────────────────────────────────────────
variable "github_owner" {
  type        = string
  description = "GitHub org or user that owns the repos"
}

variable "api_repo_name" {
  type        = string
  description = "GitHub repository name for the API"
}

variable "fe_repo_name" {
  type        = string
  description = "GitHub repository name for the FE"
}

variable "api_branch_pattern" {
  type    = string
  default = "^staging_v1$"
}

variable "fe_branch_pattern" {
  type    = string
  default = "^staging_v1$"
}

variable "api_substitutions" {
  type      = map(string)
  default   = {}
  sensitive = true
}

variable "fe_substitutions" {
  type      = map(string)
  default   = {}
  sensitive = true
}

# ── Monitoring ────────────────────────────────────────────────────────
variable "alert_email" {
  type    = string
  default = ""
}

# ── Storage (GCS) ─────────────────────────────────────────────────────
variable "gcs_buckets" {
  type = map(object({
    storage_class               = optional(string, "STANDARD")
    uniform_bucket_level_access = optional(bool, true)
    versioning                  = optional(bool, false)
    force_destroy               = optional(bool, false)
  }))
  default = {}
}

# ── GKE ──────────────────────────────────────────────────────────────
variable "gke_subnet_cidr" {
  type    = string
  default = "10.10.3.0/24"
}

variable "gke_pods_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "gke_services_cidr" {
  type    = string
  default = "10.30.0.0/16"
}

variable "gke_machine_type" {
  type    = string
  default = "e2-small"
}

variable "gke_min_node_count" {
  type    = number
  default = 0
}

variable "gke_max_node_count" {
  type    = number
  default = 3
}

variable "gke_disk_size_gb" {
  type    = number
  default = 30
}

# ── K8s Workload ─────────────────────────────────────────────────────
variable "k8s_namespace" {
  type    = string
  default = "the-s"
}

variable "k8s_app_image" {
  type    = string
  default = "gcr.io/cloudrun/hello"
}

variable "k8s_app_replicas" {
  type    = number
  default = 1
}

variable "k8s_app_command" {
  type    = list(string)
  default = []
}

variable "k8s_worker_replicas" {
  type    = number
  default = 0
}

variable "k8s_worker_command" {
  type    = list(string)
  default = []
}

variable "k8s_ingress_host" {
  type    = string
  default = ""
}

variable "k8s_configmap_data" {
  type      = map(string)
  default   = {}
  sensitive = true
}
