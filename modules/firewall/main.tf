# HTTP/HTTPS from Internet to instances with target tag (e.g. http-server)
resource "google_compute_firewall" "web_public" {
  name    = "${var.name_prefix}-fw-web"
  network = var.network_self_link

  direction     = "INGRESS"
  priority      = 1000
  source_ranges = ["0.0.0.0/0"]

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }

  target_tags = var.web_target_tags
}

# SSH only via Identity-Aware Proxy (IAP) TCP forwarding range
resource "google_compute_firewall" "ssh_iap" {
  name    = "${var.name_prefix}-fw-ssh-iap"
  network = var.network_self_link

  direction     = "INGRESS"
  priority      = 1000
  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  target_tags = var.ssh_target_tags
}

# VPC Connector → VM: MySQL (3306) and Redis (6379)
resource "google_compute_firewall" "vpc_connector_mysql" {
  count   = var.vpc_connector_cidr != "" ? 1 : 0
  name    = "${var.name_prefix}-fw-connector-mysql"
  network = var.network_self_link

  direction     = "INGRESS"
  priority      = 1000
  source_ranges = [var.vpc_connector_cidr]

  allow {
    protocol = "tcp"
    ports    = ["3306"]
  }

  target_tags = var.vm_target_tags
}

resource "google_compute_firewall" "vpc_connector_redis" {
  count   = var.vpc_connector_cidr != "" ? 1 : 0
  name    = "${var.name_prefix}-fw-connector-redis"
  network = var.network_self_link

  direction     = "INGRESS"
  priority      = 1000
  source_ranges = [var.vpc_connector_cidr]

  allow {
    protocol = "tcp"
    ports    = ["6379"]
  }

  target_tags = var.vm_target_tags
}

# Internal: allow VPC internal traffic (expand later for DB-only rules)
resource "google_compute_firewall" "internal_allow" {
  name    = "${var.name_prefix}-fw-internal"
  network = var.network_self_link

  direction     = "INGRESS"
  priority      = 2000
  source_ranges = [var.public_subnet_cidr, var.private_subnet_cidr]

  allow {
    protocol = "icmp"
  }

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }
}
