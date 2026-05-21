variable "namespace" {
  type    = string
  default = "default"
}

variable "create_namespace" {
  type    = bool
  default = true
}

variable "app_name" {
  type = string
}

# ── App Deployment (nginx sidecar + app container) ────────────────────
variable "app_image" {
  type    = string
  default = "gcr.io/cloudrun/hello"
}

variable "app_port" {
  type    = number
  default = 3000
}

variable "app_replicas" {
  type    = number
  default = 1
}

variable "app_command" {
  type    = list(string)
  default = []
}

variable "nginx_image" {
  type    = string
  default = "nginx:alpine"
}

# ── Worker Deployment (sidekiq) ───────────────────────────────────────
variable "worker_replicas" {
  type    = number
  default = 1
}

variable "worker_command" {
  type    = list(string)
  default = []
}

# ── Config ────────────────────────────────────────────────────────────
variable "configmap_data" {
  type    = map(string)
  default = {}
}

# ── Ingress ───────────────────────────────────────────────────────────
variable "ingress_enabled" {
  type    = bool
  default = true
}

variable "ingress_host" {
  type    = string
  default = ""
}

# ── Resources ─────────────────────────────────────────────────────────
variable "cpu_request" {
  type    = string
  default = "250m"
}

variable "memory_request" {
  type    = string
  default = "256Mi"
}

variable "cpu_limit" {
  type    = string
  default = "500m"
}

variable "memory_limit" {
  type    = string
  default = "512Mi"
}

variable "labels" {
  type    = map(string)
  default = {}
}
