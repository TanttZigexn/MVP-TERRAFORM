variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "repository_id" {
  type        = string
  description = "Artifact Registry repository id (not full URL)"
}

variable "description" {
  type    = string
  default = "THE_S container images"
}

variable "labels" {
  type    = map(string)
  default = {}
}

variable "cleanup_keep_count" {
  type    = number
  default = 2
}

variable "cleanup_older_than" {
  type    = string
  default = "2592000s" # 30 days
}

variable "cleanup_dry_run" {
  type    = bool
  default = false
}
