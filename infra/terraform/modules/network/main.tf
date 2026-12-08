# ==============================================================================
# Network Module: VPC, Public/Private Subnets, Routing, Cloud NAT & Firewalls
# ==============================================================================

resource "google_compute_network" "vpc" {
  name                            = "${var.name_prefix}-vpc"
  auto_create_subnetworks         = false
  routing_mode                    = "REGIONAL"
  delete_default_routes_on_create = false
  description                     = "Custom isolated VPC for AgroFactura Cloud (${var.environment})"
}

# ------------------------------------------------------------------------------
# Subnets (Public Compute Tier & Private Persistence/Backend Tier)
# ------------------------------------------------------------------------------
resource "google_compute_subnetwork" "public" {
  name                     = "${var.name_prefix}-public-subnet"
  ip_cidr_range            = var.public_subnet_cidr
  region                   = var.region
  network                  = google_compute_network.vpc.id
  private_ip_google_access = true
  description              = "Public-tier subnet hosting containerized AgroFactura application gateway"

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_subnetwork" "private" {
  name                     = "${var.name_prefix}-private-subnet"
  ip_cidr_range            = var.private_subnet_cidr
  region                   = var.region
  network                  = google_compute_network.vpc.id
  private_ip_google_access = true
  description              = "Private isolated backend subnet reserved for internal workloads"

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# ------------------------------------------------------------------------------
# Routing Table & Controlled Cloud NAT Egress
# ------------------------------------------------------------------------------
resource "google_compute_route" "public_internet_egress" {
  name             = "${var.name_prefix}-public-egress-route"
  network          = google_compute_network.vpc.id
  dest_range       = "0.0.0.0/0"
  next_hop_gateway = "default-internet-gateway"
  priority         = 1000
  tags             = ["agrofactura-app-server"]
  description      = "Controlled outbound route for tagged application hosts via default internet gateway"
}

resource "google_compute_router" "nat_router" {
  name        = "${var.name_prefix}-cloud-router"
  region      = var.region
  network     = google_compute_network.vpc.id
  description = "Cloud Router managing controlled NAT egress for private resources"
}

resource "google_compute_router_nat" "cloud_nat" {
  name                               = "${var.name_prefix}-cloud-nat"
  router                             = google_compute_router.nat_router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.private.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# ------------------------------------------------------------------------------
# Least-Privilege Firewall Rules (Security Groups Equivalent)
# ------------------------------------------------------------------------------
resource "google_compute_firewall" "allow_iap_ssh" {
  name        = "${var.name_prefix}-allow-iap-ssh"
  network     = google_compute_network.vpc.id
  direction   = "INGRESS"
  priority    = 1000
  description = "Allow SSH exclusively via GCP Identity-Aware Proxy (35.235.240.0/20)"

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["agrofactura-iap-ssh"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_app_ingress" {
  name        = "${var.name_prefix}-allow-app-ingress"
  network     = google_compute_network.vpc.id
  direction   = "INGRESS"
  priority    = 1100
  description = "Allow HTTP/HTTPS/FastAPI dashboard access only from trusted operator CIDRs"

  allow {
    protocol = "tcp"
    ports    = ["80", "443", "8000"]
  }

  source_ranges = var.allowed_app_cidrs
  target_tags   = ["agrofactura-app-server"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_internal_vpc" {
  name        = "${var.name_prefix}-allow-internal-vpc"
  network     = google_compute_network.vpc.id
  direction   = "INGRESS"
  priority    = 1200
  description = "Allow internal traffic exclusively between public and private VPC subnets"

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = [var.public_subnet_cidr, var.private_subnet_cidr]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "deny_all_ingress_fallback" {
  name        = "${var.name_prefix}-deny-all-ingress"
  network     = google_compute_network.vpc.id
  direction   = "INGRESS"
  priority    = 65534
  description = "Explicit default-deny fallback rule with audit logging"

  deny {
    protocol = "all"
  }

  source_ranges = ["0.0.0.0/0"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}
