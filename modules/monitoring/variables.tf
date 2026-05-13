variable "project_id" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "alert_email" {
  type        = string
  default     = ""
  description = "If set, creates a Cloud Monitoring email notification channel"
}
