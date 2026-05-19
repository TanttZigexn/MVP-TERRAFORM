output "vpc_id" {
  value = module.networking.network_id
}

output "artifact_registry_repository_url_prefix" {
  value = module.artifact_registry.repository_url_prefix
}

output "api_instance_external_ip" {
  value = module.compute_engine.instance_external_ip
}

output "api_instance_name" {
  value = module.compute_engine.instance_name
}

output "api_vm_service_account" {
  value = module.compute_engine.vm_service_account_email
}

output "ssh_via_iap_hint" {
  value = "gcloud compute ssh ${module.compute_engine.instance_name} --zone=${var.zone} --project=${var.project_id} --tunnel-through-iap"
}

output "api_cloud_run_url" {
  value = module.cloud_run.api_service_url
}

output "fe_cloud_run_url" {
  value = module.cloud_run.fe_service_url
}

output "monitoring_notification_channel_id" {
  value = module.monitoring.notification_channel_id
}

# ── GKE ──────────────────────────────────────────────────────────────
output "gke_cluster_name" {
  value = module.gke.cluster_name
}

output "gke_cluster_location" {
  value = module.gke.cluster_location
}

output "gke_connect_hint" {
  value = "gcloud container clusters get-credentials ${module.gke.cluster_name} --zone=${module.gke.cluster_location} --project=${var.project_id}"
}

output "k8s_deployment_name" {
  value = module.k8s_workload.deployment_name
}

output "k8s_configmap_name" {
  value = module.k8s_workload.configmap_name
}

output "k8s_namespace" {
  value = module.k8s_workload.namespace
}
