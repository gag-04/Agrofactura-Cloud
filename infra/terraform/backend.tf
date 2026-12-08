# ==============================================================================
# Remote State & State Locking Configuration (HCP Terraform / Terraform Cloud)
# ==============================================================================
# Before running `terraform init` against the remote backend:
#   1. Authenticate once with: terraform login
#   2. Create your organization and workspace in https://app.terraform.io
#      OR export: export TF_CLOUD_ORGANIZATION="<tu-organizacion-hcp>"
#   3. For offline syntax validation / CI linting without remote credentials:
#      terraform init -backend=false && terraform validate
# ==============================================================================

terraform {
  cloud {
    # Organization is supplied dynamically via TF_CLOUD_ORGANIZATION env var
    # (or uncomment and set organization = "<tu-organizacion-hcp>" explicitly).
    workspaces {
      name = "agrofactura-cloud-hito3"
    }
  }
}
