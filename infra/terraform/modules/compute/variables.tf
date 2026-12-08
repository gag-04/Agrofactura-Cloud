variable "gcp_project_id" {
  description = "GCP Project ID where IAM bindings for the VM service account are created."
  type        = string
}

variable "name_prefix" {
  description = "Resource naming prefix combining project and environment."
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)."
  type        = string
}

variable "zone" {
  description = "GCP zone where the Compute Engine instance runs."
  type        = string
}

variable "machine_type" {
  description = "Compute Engine machine type (e.g., e2-micro, e2-small)."
  type        = string
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB."
  type        = number
}

variable "private_subnet_id" {
  description = "ID of the private isolated subnet where the hardened Compute Engine host runs (Zero-Trust: no public IP)."
  type        = string
}

variable "data_disk_self_link" {
  description = "Self-link URI of the persistent data disk to attach."
  type        = string
}

variable "repository_url" {
  description = "Public Git repository URL containing AgroFactura Cloud."
  type        = string
}

variable "repository_branch" {
  description = "Git branch to deploy."
  type        = string
}
