variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "global"
}

variable "api_trigger_name" {
  type    = string
  default = "deploy-api"
}

variable "fe_trigger_name" {
  type    = string
  default = "deploy-fe"
}

variable "api_repo_name" {
  type        = string
  description = "GitHub repository name for the API"
}

variable "api_repo_owner" {
  type        = string
  description = "GitHub repository owner for the API"
}

variable "fe_repo_name" {
  type        = string
  description = "GitHub repository name for the FE"
}

variable "fe_repo_owner" {
  type        = string
  description = "GitHub repository owner for the FE"
}

variable "api_branch_pattern" {
  type    = string
  default = "^staging_v1$"
}

variable "fe_branch_pattern" {
  type    = string
  default = "^staging_v1$"
}

variable "api_build_config" {
  type    = string
  default = "cloudbuild.staging.yaml"
}

variable "fe_build_config" {
  type    = string
  default = "cloudbuild.staging.yaml"
}

variable "service_account_id" {
  type        = string
  description = "Full service account resource ID for Cloud Build triggers"
}

variable "api_substitutions" {
  type        = map(string)
  default     = {}
  description = "Substitution variables for API trigger (sensitive values)"
}

variable "fe_substitutions" {
  type        = map(string)
  default     = {}
  description = "Substitution variables for FE trigger (sensitive values)"
}
