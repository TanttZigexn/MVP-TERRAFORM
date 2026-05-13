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

variable "app_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "machine_type" {
  type    = string
  default = "e2-small"
}

variable "preemptible" {
  type        = bool
  default     = false
  description = "Cheaper but VM can be preempted"
}

variable "boot_disk_gb" {
  type    = number
  default = 30
}

variable "boot_image" {
  type    = string
  default = "ubuntu-os-cloud/ubuntu-2204-lts"
}

variable "subnetwork_self_link" {
  type = string
}

variable "artifact_registry_repository_id" {
  type        = string
  default     = ""
  description = "Repository id only (not full path); empty skips IAM binding"
}

variable "network_tags" {
  type        = list(string)
  default     = []
  description = "Extra network tags in addition to http-server, iap-ssh"
}

variable "labels" {
  type    = map(string)
  default = {}
}

variable "deletion_protection" {
  type        = bool
  default     = false
  description = "Set true for production to prevent accidental destroy"
}

variable "db_name" {
  type    = string
  default = ""
}

variable "db_username" {
  type    = string
  default = ""
}

variable "db_password" {
  type      = string
  default   = ""
  sensitive = true
}

variable "vpc_connector_cidr" {
  type        = string
  default     = ""
  description = "VPC connector CIDR — MySQL user granted access from this range"
}
