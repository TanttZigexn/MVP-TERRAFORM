output "deployment_name" {
  value = kubernetes_deployment_v1.app.metadata[0].name
}

output "worker_deployment_name" {
  value = var.worker_replicas > 0 ? kubernetes_deployment_v1.worker[0].metadata[0].name : null
}

output "service_name" {
  value = kubernetes_service_v1.app.metadata[0].name
}

output "configmap_name" {
  value = kubernetes_config_map_v1.app.metadata[0].name
}

output "ingress_name" {
  value = var.ingress_enabled ? kubernetes_ingress_v1.app[0].metadata[0].name : null
}

output "namespace" {
  value = var.namespace
}
