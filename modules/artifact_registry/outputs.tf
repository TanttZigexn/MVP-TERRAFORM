output "repository_id" {
  value = google_artifact_registry_repository.docker.repository_id
}

output "repository_url_prefix" {
  description = "Docker registry host/path prefix without image name"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.docker.repository_id}"
}
