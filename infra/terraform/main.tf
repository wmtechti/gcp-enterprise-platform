terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }

  # Partial backend configuration (Fase 3).
  # Local validation uses `terraform init -backend=false`.
  # To use remote state, supply the values at init time (Sub-atividade 4 / CI),
  # e.g.:
  #   terraform init -backend-config="bucket=<tfstate-bucket>"
  # The GCS bucket must exist BEFORE the first `terraform init` with this
  # backend enabled (chicken-and-egg bootstrap, same as Fases 1-2).
  backend "gcs" {}
}

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

locals {
  common_labels = merge(
    {
      project   = "gcp-enterprise-platform"
      phase     = "3"
      managedby = "terraform"
    },
    var.labels,
  )

  name_prefix = "${var.project_name}-${var.environment}"

  # When var.backend_image / var.frontend_image are empty, build the reference
  # from the Artifact Registry repository created by this module + image_tag.
  # Sub-atividade 4 (deploy.yml) pushes to Artifact Registry and is expected
  # to supply the full reference (or just the tag).
  backend_image_full  = var.backend_image != "" ? var.backend_image : "${var.gcp_region}-docker.pkg.dev/${var.gcp_project_id}/${google_artifact_registry_repository.servicedesk.repository_id}/servicedesk-backend:${var.image_tag}"
  frontend_image_full = var.frontend_image != "" ? var.frontend_image : "${var.gcp_region}-docker.pkg.dev/${var.gcp_project_id}/${google_artifact_registry_repository.servicedesk.repository_id}/servicedesk-frontend:${var.image_tag}"

  # Bucket names are globally unique; default derives from the project id
  # (placeholder until tfvars supplies the real project).
  bucket_name = var.storage_bucket_name != "" ? var.storage_bucket_name : "${var.gcp_project_id}-servicedesk-attachments"

  # Secrets Manager shells (secret resources) are always created; a
  # secret_version is only written when a value was supplied (or the managed
  # DB connection string can be built). Empty = populate later via Secret
  # Manager / GitHub Secrets, never via a committed file (see secrets.tf).
  external_secret_enabled = !var.enable_managed_db && var.external_database_url != ""
  jwt_secret_enabled      = var.jwt_secret != ""

  managed_connection_string = var.enable_managed_db ? "Host=${google_sql_database_instance.managed[0].public_ip_address};Port=5432;Database=${var.db_name};Username=${var.db_username};Password=${var.db_password};SSL Mode=Require" : ""

  connection_string_source = var.enable_managed_db ? "managed-cloud-sql" : (local.external_secret_enabled ? "external-via-secret-manager" : "external-secret-shell-empty-until-populated")
}
