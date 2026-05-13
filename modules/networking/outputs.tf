output "network_id" {
  value = google_compute_network.vpc.id
}

output "network_self_link" {
  value = google_compute_network.vpc.self_link
}

output "public_subnet_self_link" {
  value = google_compute_subnetwork.public.self_link
}

output "private_subnet_self_link" {
  value = google_compute_subnetwork.private.self_link
}

output "public_subnet_name" {
  value = google_compute_subnetwork.public.name
}

output "vpc_connector_id" {
  value = var.create_vpc_connector ? google_vpc_access_connector.connector[0].id : null
}

output "vpc_connector_cidr" {
  value = var.vpc_connector_cidr
}

output "network_name" {
  value = google_compute_network.vpc.name
}
