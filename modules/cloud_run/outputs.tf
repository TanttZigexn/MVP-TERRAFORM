output "api_service_url" {
  value = google_cloud_run_v2_service.api.uri
}

output "fe_service_url" {
  value = google_cloud_run_v2_service.fe.uri
}

output "api_service_name" {
  value = google_cloud_run_v2_service.api.name
}

output "fe_service_name" {
  value = google_cloud_run_v2_service.fe.name
}

output "migrate_job_name" {
  value = google_cloud_run_v2_job.migrate.name
}
