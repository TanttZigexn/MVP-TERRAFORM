variable "name_prefix" {
  type = string
}

variable "network_self_link" {
  type        = string
  description = "VPC self link"
}

variable "public_subnet_cidr" {
  type = string
}

variable "private_subnet_cidr" {
  type = string
}

variable "web_target_tags" {
  type        = list(string)
  default     = ["http-server"]
  description = "VM must use one of these tags to receive 80/443 from Internet"
}

variable "ssh_target_tags" {
  type        = list(string)
  default     = ["iap-ssh"]
  description = "VM must use one of these tags for SSH from IAP only"
}

variable "vpc_connector_cidr" {
  type        = string
  default     = ""
  description = "VPC connector CIDR range for Cloud Run → VM firewall rules"
}

variable "vm_target_tags" {
  type        = list(string)
  default     = ["http-server"]
  description = "Target tags for VM receiving traffic from VPC connector"
}
