resource "google_monitoring_notification_channel" "email" {
  count        = var.alert_email != "" ? 1 : 0
  project      = var.project_id
  display_name = "${var.name_prefix} email alerts"
  type         = "email"

  labels = {
    email_address = var.alert_email
  }

  enabled = true
}
