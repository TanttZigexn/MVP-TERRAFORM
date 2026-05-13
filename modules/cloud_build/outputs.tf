output "api_trigger_id" {
  value = google_cloudbuild_trigger.api.trigger_id
}

output "fe_trigger_id" {
  value = google_cloudbuild_trigger.fe.trigger_id
}
