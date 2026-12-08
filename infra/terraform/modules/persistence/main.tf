# ==============================================================================
# Persistence Module: Persistent Block Storage & Automated Snapshot Policy
# ==============================================================================

resource "google_compute_disk" "data_disk" {
  name        = "${var.name_prefix}-pgdata-disk"
  type        = "pd-standard"
  zone        = var.zone
  size        = var.data_disk_size_gb
  description = "Persistent block storage volume for AgroFactura PostgreSQL data and backups"

  labels = {
    role        = "database-persistence"
    environment = var.environment
    managed_by  = "terraform"
  }
}

resource "google_compute_resource_policy" "daily_snapshot" {
  name        = "${var.name_prefix}-daily-snapshot-policy"
  region      = var.region
  description = "Automated daily backup schedule for AgroFactura persistent database volume"

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = "03:00"
      }
    }

    retention_policy {
      max_retention_days    = 7
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }

    snapshot_properties {
      storage_locations = [var.region]
      labels = {
        backup_scope = "agrofactura-pgdata"
        environment  = var.environment
      }
    }
  }
}

resource "google_compute_disk_resource_policy_attachment" "data_disk_backup" {
  name = google_compute_resource_policy.daily_snapshot.name
  disk = google_compute_disk.data_disk.name
  zone = var.zone
}
