output "instance_id" {
  description = "Unique resource ID of the Compute Engine host."
  value       = google_compute_instance.app_host.instance_id
}

output "instance_name" {
  description = "Name of the Compute Engine instance."
  value       = google_compute_instance.app_host.name
}

output "machine_type" {
  description = "Configured GCE machine type."
  value       = google_compute_instance.app_host.machine_type
}

output "private_ip" {
  description = "Internal VPC IP address assigned to the Compute Engine host."
  value       = google_compute_instance.app_host.network_interface[0].network_ip
}

output "service_account_email" {
  description = "Email of the dedicated least-privilege Service Account attached to the VM."
  value       = google_service_account.vm_sa.email
}
