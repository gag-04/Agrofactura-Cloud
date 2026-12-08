variable "name_prefix" {
  description = "Resource naming prefix combining project and environment."
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)."
  type        = string
}

variable "region" {
  description = "GCP region where the snapshot resource policy is created."
  type        = string
}

variable "zone" {
  description = "GCP zone where the zonal persistent block disk resides."
  type        = string
}

variable "data_disk_size_gb" {
  description = "Size of the persistent block disk in GB."
  type        = number
}
