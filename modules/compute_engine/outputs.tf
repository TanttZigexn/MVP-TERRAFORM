output "instance_name" {
  value = google_compute_instance.api.name
}

output "instance_self_link" {
  value = google_compute_instance.api.self_link
}

output "instance_external_ip" {
  value = google_compute_instance.api.network_interface[0].access_config[0].nat_ip
}

output "vm_service_account_email" {
  value = google_service_account.api_vm.email
}
