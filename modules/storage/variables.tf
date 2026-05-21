variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "buckets" {
  type = map(object({
    storage_class               = optional(string, "STANDARD")
    uniform_bucket_level_access = optional(bool, true)
    versioning                  = optional(bool, false)
    force_destroy               = optional(bool, false)
  }))
  default = {}
}

variable "labels" {
  type    = map(string)
  default = {}
}
