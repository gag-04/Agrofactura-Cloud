# ==============================================================================
# Compute Module: Hardened Shielded VM + Least-Privilege Service Account
# ==============================================================================

resource "google_service_account" "vm_sa" {
  account_id   = "${var.name_prefix}-vm-sa"
  display_name = "AgroFactura Cloud Compute Runtime Service Account"
  description  = "Dedicated least-privilege Service Account for the containerized AgroFactura host"
}

resource "google_project_iam_member" "logging_writer" {
  project = var.gcp_project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.vm_sa.email}"
}

resource "google_project_iam_member" "monitoring_writer" {
  project = var.gcp_project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.vm_sa.email}"
}

resource "google_compute_instance" "app_host" {
  name                      = "${var.name_prefix}-app-vm"
  machine_type              = var.machine_type
  zone                      = var.zone
  can_ip_forward            = false
  deletion_protection       = false
  allow_stopping_for_update = true
  description               = "AgroFactura Cloud containerized runtime host (Docker Compose + persistent data disk)"

  tags = [
    "agrofactura-app-server",
    "agrofactura-iap-ssh",
  ]

  labels = {
    role        = "application-host"
    environment = var.environment
    managed_by  = "terraform"
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = var.boot_disk_size_gb
      type  = "pd-standard"
    }
  }

  attached_disk {
    source      = var.data_disk_self_link
    device_name = "agrofactura-data"
    mode        = "READ_WRITE"
  }

  network_interface {
    subnetwork = var.private_subnet_id
  }

  service_account {
    email = google_service_account.vm_sa.email
    scopes = [
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring.write",
    ]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  metadata = {
    enable-oslogin         = "TRUE"
    block-project-ssh-keys = "TRUE"
    serial-port-enable     = "FALSE"
    startup-script = templatefile("${path.module}/templates/startup.sh.tpl", {
      repository_url    = var.repository_url
      repository_branch = var.repository_branch
      data_device_name  = "agrofactura-data"
    })
  }
}
