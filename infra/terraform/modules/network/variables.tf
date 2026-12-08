variable "name_prefix" {
  description = "Resource naming prefix combining project and environment."
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)."
  type        = string
}

variable "region" {
  description = "GCP region where subnets and Cloud Router/NAT are deployed."
  type        = string
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet."
  type        = string
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private isolated subnet."
  type        = string
}

variable "allowed_app_cidrs" {
  description = "List of trusted CIDR blocks permitted to access the AgroFactura application ports."
  type        = list(string)
}
