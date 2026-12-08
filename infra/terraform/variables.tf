variable "gcp_project_id" {
  description = "Google Cloud Platform project ID where AgroFactura Cloud infrastructure will be provisioned."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.gcp_project_id))
    error_message = "gcp_project_id debe tener entre 6 y 30 caracteres en minúscula (letras, números o guiones)."
  }
}

variable "gcp_region" {
  description = "GCP region for regional resources (us-central1 supports Always Free e2-micro & pd-standard)."
  type        = string
  default     = "us-central1"
}

variable "gcp_zone" {
  description = "GCP compute availability zone inside the selected region."
  type        = string
  default     = "us-central1-a"
}

variable "environment" {
  description = "Deployment environment identifier (dev, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment debe ser uno de: dev, staging, prod."
  }
}

variable "project_prefix" {
  description = "Prefix applied to provisioned cloud resources for clear naming and auditing."
  type        = string
  default     = "agrofactura"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.project_prefix))
    error_message = "project_prefix solo admite minúsculas, números y guiones (3-20 caracteres)."
  }
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public-facing compute subnet."
  type        = string
  default     = "10.10.1.0/24"

  validation {
    condition     = can(cidrhost(var.public_subnet_cidr, 0))
    error_message = "public_subnet_cidr debe ser una dirección CIDR IPv4 válida."
  }
}

variable "private_subnet_cidr" {
  description = "CIDR block for the isolated private persistence/backend subnet."
  type        = string
  default     = "10.10.2.0/24"

  validation {
    condition     = can(cidrhost(var.private_subnet_cidr, 0))
    error_message = "private_subnet_cidr debe ser una dirección CIDR IPv4 válida."
  }
}

variable "allowed_app_cidrs" {
  description = "List of trusted CIDR ranges allowed to reach the AgroFactura web UI and API (ports 80/443/8000). Restrict to your public IP (/32) for least privilege."
  type        = list(string)
  default     = ["192.0.2.1/32"]

  validation {
    condition     = length(var.allowed_app_cidrs) > 0 && alltrue([for cidr in var.allowed_app_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Cada elemento de allowed_app_cidrs debe ser un bloque CIDR IPv4 válido."
  }
}

variable "machine_type" {
  description = "GCE machine type for the application host (e2-micro qualifies for GCP Always Free in US regions)."
  type        = string
  default     = "e2-micro"
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB for the Compute Engine instance."
  type        = number
  default     = 15

  validation {
    condition     = var.boot_disk_size_gb >= 10 && var.boot_disk_size_gb <= 100
    error_message = "boot_disk_size_gb debe estar entre 10 y 100 GB."
  }
}

variable "data_disk_size_gb" {
  description = "Persistent data disk size in GB for PostgreSQL and document volumes (up to 30 GB pd-standard is Always Free)."
  type        = number
  default     = 15

  validation {
    condition     = var.data_disk_size_gb >= 10 && var.data_disk_size_gb <= 500
    error_message = "data_disk_size_gb debe estar entre 10 y 500 GB."
  }
}

variable "repository_url" {
  description = "Public Git repository URL cloned on the Compute Engine host to run the Docker Compose stack."
  type        = string
  default     = "https://github.com/gag-04/Agrofactura-Cloud.git"
}

variable "repository_branch" {
  description = "Git branch deployed on the Compute Engine host."
  type        = string
  default     = "main"
}

variable "enable_required_apis" {
  description = "Whether Terraform should automatically enable required GCP APIs (compute.googleapis.com)."
  type        = bool
  default     = true
}
