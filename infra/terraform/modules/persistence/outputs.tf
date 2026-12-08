output "disk_id" {
  description = "Fully qualified resource ID of the persistent data disk."
  value       = google_compute_disk.data_disk.id
}

output "disk_self_link" {
  description = "Self-link URI of the persistent data disk for compute attachment."
  value       = google_compute_disk.data_disk.self_link
}

output "disk_name" {
  description = "Name of the persistent block storage disk."
  value       = google_compute_disk.data_disk.name
}

output "snapshot_policy_name" {
  description = "Name of the automated daily snapshot schedule policy."
  value       = google_compute_resource_policy.daily_snapshot.name
}
