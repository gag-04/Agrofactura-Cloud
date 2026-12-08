output "vpc_id" {
  description = "Custom VPC ID provisioned for AgroFactura Cloud."
  value       = module.network.vpc_id
}

output "public_subnet_id" {
  description = "Public-tier subnet ID."
  value       = module.network.public_subnet_id
}

output "private_subnet_id" {
  description = "Private isolated backend subnet ID."
  value       = module.network.private_subnet_id
}

output "app_firewall_name" {
  description = "Least-privilege application ingress firewall rule name."
  value       = module.network.app_firewall_name
}

output "ssh_firewall_name" {
  description = "IAP-restricted SSH & tunnel firewall rule name."
  value       = module.network.ssh_firewall_name
}

output "persistent_disk_name" {
  description = "Persistent block storage disk name storing PostgreSQL data."
  value       = module.persistence.disk_name
}

output "snapshot_policy_name" {
  description = "Automated daily snapshot policy attached to persistent disk."
  value       = module.persistence.snapshot_policy_name
}

output "vm_instance_name" {
  description = "Compute Engine instance name running AgroFactura Cloud."
  value       = module.compute.instance_name
}

output "vm_machine_type" {
  description = "Configured Compute Engine machine type."
  value       = module.compute.machine_type
}

output "vm_private_ip" {
  description = "Private internal VPC IP address of the application host."
  value       = module.compute.private_ip
}

output "vm_service_account" {
  description = "Dedicated least-privilege Service Account bound to the VM."
  value       = module.compute.service_account_email
}

output "iap_ssh_command" {
  description = "Command to open an encrypted SSH session via GCP Identity-Aware Proxy."
  value       = "gcloud compute ssh ${module.compute.instance_name} --zone=${var.gcp_zone} --project=${var.gcp_project_id} --tunnel-through-iap"
}

output "iap_ui_tunnel_command" {
  description = "Command to forward local port 8000 securely to AgroFactura Cloud UI via IAP."
  value       = "gcloud compute start-iap-tunnel ${module.compute.instance_name} 8000 --local-host-port=localhost:8000 --zone=${var.gcp_zone} --project=${var.gcp_project_id}"
}
