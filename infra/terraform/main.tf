# ==============================================================================
# AgroFactura Cloud - Root Terraform Infrastructure Composition (Hito 3)
# ==============================================================================

locals {
  name_prefix = "${var.project_prefix}-${var.environment}"
}

# ------------------------------------------------------------------------------
# Enable Required GCP APIs Safely (never disable on destroy)
# ------------------------------------------------------------------------------
resource "google_project_service" "compute_api" {
  count              = var.enable_required_apis ? 1 : 0
  project            = var.gcp_project_id
  service            = "compute.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iap_api" {
  count              = var.enable_required_apis ? 1 : 0
  project            = var.gcp_project_id
  service            = "iap.googleapis.com"
  disable_on_destroy = false
}

# ------------------------------------------------------------------------------
# Layer 1: Network (VPC, Public/Private Subnets, Cloud NAT, Firewall Rules)
# ------------------------------------------------------------------------------
module "network" {
  source = "./modules/network"

  name_prefix         = local.name_prefix
  environment         = var.environment
  region              = var.gcp_region
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  allowed_app_cidrs   = var.allowed_app_cidrs

  depends_on = [google_project_service.compute_api]
}

# ------------------------------------------------------------------------------
# Layer 2: Persistence (Block Storage + Daily Automated Snapshot Policy)
# ------------------------------------------------------------------------------
module "persistence" {
  source = "./modules/persistence"

  name_prefix       = local.name_prefix
  environment       = var.environment
  region            = var.gcp_region
  zone              = var.gcp_zone
  data_disk_size_gb = var.data_disk_size_gb

  depends_on = [google_project_service.compute_api]
}

# ------------------------------------------------------------------------------
# Layer 3: Compute (Hardened Shielded VM running AgroFactura Compose Stack)
# ------------------------------------------------------------------------------
module "compute" {
  source = "./modules/compute"

  gcp_project_id      = var.gcp_project_id
  name_prefix         = local.name_prefix
  environment         = var.environment
  zone                = var.gcp_zone
  machine_type        = var.machine_type
  boot_disk_size_gb   = var.boot_disk_size_gb
  private_subnet_id   = module.network.private_subnet_id
  data_disk_self_link = module.persistence.disk_self_link
  repository_url      = var.repository_url
  repository_branch   = var.repository_branch

  depends_on = [
    module.network,
    module.persistence,
    google_project_service.iap_api,
  ]
}
