variable "gcp_project_id" {
  description = "GCP project ID. Placeholder default so `terraform validate` passes without real values; replace via terraform.tfvars (gitignored) or TF_VAR_gcp_project_id before any real apply."
  type        = string
  default     = "your-gcp-project-id"
}

variable "gcp_region" {
  description = "GCP region for all resources (coherent with .env.example GCP_REGION)."
  type        = string
  default     = "southamerica-east1"
}

variable "gcp_zone" {
  description = "GCP zone, only used by the optional managed Cloud SQL instance (location preference)."
  type        = string
  default     = "southamerica-east1-a"
}

variable "project_name" {
  description = "Project name used as prefix for resource names/labels."
  type        = string
  default     = "servicedesk"
}

variable "environment" {
  description = "Environment name (e.g. dev, prod) used as suffix for resource names/labels."
  type        = string
  default     = "dev"
}

variable "labels" {
  description = "Additional labels merged over the common labels (project/phase/managedby). GCP label keys must be lowercase."
  type        = map(string)
  default     = {}
}

variable "artifact_registry_repository" {
  description = "Artifact Registry Docker repository id (created by this module)."
  type        = string
  default     = "servicedesk"
}

variable "backend_service_name" {
  description = "Name of the backend Cloud Run service (backend container listens on 8080)."
  type        = string
  default     = "servicedesk-backend"
}

variable "frontend_service_name" {
  description = "Name of the frontend Cloud Run service (nginx container listens on 80)."
  type        = string
  default     = "servicedesk-frontend"
}

variable "backend_image" {
  description = "Full backend container image reference. Empty (default) = Artifact Registry URL created by this module + image_tag. Sub-atividade 4 (deploy.yml) is expected to fill this (or push the tag)."
  type        = string
  default     = ""
}

variable "frontend_image" {
  description = "Full frontend container image reference. Empty (default) = Artifact Registry URL created by this module + image_tag."
  type        = string
  default     = ""
}

variable "image_tag" {
  description = "Tag appended to the Artifact Registry URL when var.backend_image / var.frontend_image are empty."
  type        = string
  default     = "latest"
}

variable "cloud_run_max_instance_count" {
  description = "Cloud Run max_instance_count for both services. 1 keeps the demo at minimum cost; min_instance_count is always 0 (scale-to-zero)."
  type        = number
  default     = 1
}

variable "backend_cpu" {
  description = "CPU limit for the backend container (Cloud Run cpu units, e.g. \"1\")."
  type        = string
  default     = "1"
}

variable "backend_memory" {
  description = "Memory limit for the backend container (e.g. \"512Mi\")."
  type        = string
  default     = "512Mi"
}

variable "frontend_cpu" {
  description = "CPU limit for the frontend container."
  type        = string
  default     = "1"
}

variable "frontend_memory" {
  description = "Memory limit for the frontend container (nginx serving static files)."
  type        = string
  default     = "256Mi"
}

variable "storage_bucket_name" {
  description = "GCS bucket name for ticket attachments (globally unique). Empty (default) = \"<project_id>-servicedesk-attachments\"."
  type        = string
  default     = ""
}

variable "enable_managed_db" {
  description = "When true, create google_sql_database_instance PostgreSQL 16 and build the connection string from it. When false (default/demo, zero DB cost), use external_database_url via Secret Manager."
  type        = bool
  default     = false
}

variable "external_database_url" {
  description = "External PostgreSQL connection string used when enable_managed_db=false. Stored as a Secret Manager secret_version only when non-empty. Never commit a real value; supply via TF_VAR_external_database_url or a gitignored tfvars."
  type        = string
  default     = ""
  sensitive   = true
}

variable "jwt_secret" {
  description = "JWT signing secret injected into the backend as Jwt__Secret via Secret Manager. Written as a secret_version only when non-empty. Supply via TF_VAR_jwt_secret; never commit."
  type        = string
  default     = ""
  sensitive   = true
}

variable "jwt_issuer" {
  description = "JWT issuer (Jwt__Issuer), coherent with appsettings.json / docker-compose.yml."
  type        = string
  default     = "ServiceDeskAPI"
}

variable "jwt_audience" {
  description = "JWT audience (Jwt__Audience), coherent with appsettings.json / docker-compose.yml."
  type        = string
  default     = "ServiceDeskClient"
}

variable "db_name" {
  description = "Database name on the managed Cloud SQL instance (only when enable_managed_db=true)."
  type        = string
  default     = "servicedesk"
}

variable "db_username" {
  description = "Database user for the managed Cloud SQL instance (only when enable_managed_db=true)."
  type        = string
  default     = "servicedeskadmin"
}

variable "db_password" {
  description = "Database password for the managed Cloud SQL instance (required when enable_managed_db=true, via TF_VAR_db_password). No default on purpose; never commit a real value."
  type        = string
  default     = null
  sensitive   = true
}

variable "db_tier" {
  description = "Machine tier for the managed Cloud SQL instance (only when enable_managed_db=true). db-f1-micro is the smallest shared-core tier accepted for PostgreSQL."
  type        = string
  default     = "db-f1-micro"
}

variable "db_deletion_protection" {
  description = "Cloud SQL deletion protection. False keeps destroy/recreate easy in this demo project (same pragmatic default as Fases 1-2); enable before any non-dev use."
  type        = bool
  default     = false
}

variable "uptime_check_host" {
  description = "Host checked by the uptime check (Cloud Run service URI host, without https://). Placeholder default; replace via tfvars/TF_VAR_uptime_check_host after the first apply exposes the backend URI."
  type        = string
  default     = "example.com"
}
