variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "zone" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "network_id" {
  type = string
}

# ── Subnet CIDRs ─────────────────────────────────────────────────────
variable "gke_subnet_cidr" {
  type    = string
  default = "10.10.3.0/24"
}

variable "pods_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "services_cidr" {
  type    = string
  default = "10.30.0.0/16"
}

# ── Node Pool ─────────────────────────────────────────────────────────
variable "machine_type" {
  type    = string
  default = "e2-small"
}

variable "min_node_count" {
  type    = number
  default = 0
}

variable "max_node_count" {
  type    = number
  default = 3
}

variable "disk_size_gb" {
  type    = number
  default = 30
}

variable "deletion_protection" {
  type    = bool
  default = false
}

variable "labels" {
  type    = map(string)
  default = {}
}

# ── Firewall ──────────────────────────────────────────────────────────
variable "vm_target_tags" {
  type    = list(string)
  default = ["http-server"]
}
