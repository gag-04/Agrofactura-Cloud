output "vpc_id" {
  description = "ID of the custom AgroFactura Cloud VPC."
  value       = google_compute_network.vpc.id
}

output "vpc_self_link" {
  description = "Self-link URI of the custom VPC."
  value       = google_compute_network.vpc.self_link
}

output "public_subnet_id" {
  description = "ID of the public-tier subnet."
  value       = google_compute_subnetwork.public.id
}

output "private_subnet_id" {
  description = "ID of the private isolated backend subnet."
  value       = google_compute_subnetwork.private.id
}

output "app_firewall_name" {
  description = "Name of the least-privilege application ingress firewall rule (useful for drift verification)."
  value       = google_compute_firewall.allow_app_ingress.name
}

output "ssh_firewall_name" {
  description = "Name of the IAP-restricted SSH firewall rule."
  value       = google_compute_firewall.allow_iap_ssh.name
}
