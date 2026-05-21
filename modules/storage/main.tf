resource "google_storage_bucket" "buckets" {
  for_each = var.buckets

  name                        = each.key
  project                     = var.project_id
  location                    = var.region
  storage_class               = each.value.storage_class
  uniform_bucket_level_access = each.value.uniform_bucket_level_access
  force_destroy               = each.value.force_destroy
  labels                      = var.labels

  versioning {
    enabled = each.value.versioning
  }
}
