variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "api_image" {
  type        = string
  description = "Initial container image for the API service (subsequent deploys via Cloud Build)"
  default     = "gcr.io/cloudrun/hello"
}

variable "fe_image" {
  type        = string
  description = "Initial container image for the FE service (subsequent deploys via Cloud Build)"
  default     = "gcr.io/cloudrun/hello"
}

variable "api_service_name" {
  type = string
}

variable "fe_service_name" {
  type = string
}

variable "migrate_job_name" {
  type    = string
  default = "the-s-api-migrate"
}

variable "vpc_connector_id" {
  type        = string
  description = "Full VPC connector resource ID"
}

variable "api_env_vars" {
  type        = map(string)
  default     = {}
  description = "Environment variables for API service (set sensitive vars via Cloud Build trigger)"
}

variable "api_port" {
  type    = number
  default = 8080
}

variable "fe_port" {
  type    = number
  default = 8080
}

variable "api_max_instances" {
  type    = number
  default = 3
}

variable "fe_max_instances" {
  type    = number
  default = 3
}

variable "api_memory" {
  type    = string
  default = "512Mi"
}

variable "fe_memory" {
  type    = string
  default = "256Mi"
}
