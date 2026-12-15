output "artifact_registry_repository_id" {
  description = "Artifact Registry repository id (push target prefix for the images)."
  value       = google_artifact_registry_repository.servicedesk.repository_id
}

output "artifact_registry_location" {
  description = "Artifact Registry location (region)."
  value       = google_artifact_registry_repository.servicedesk.location
}

output "backend_service_name" {
  description = "Backend Cloud Run service name."
  value       = google_cloud_run_v2_service.backend.name
}

output "backend_url" {
  description = "Backend Cloud Run service URI (use its host for var.uptime_check_host)."
  value       = google_cloud_run_v2_service.backend.uri
}

output "frontend_service_name" {
  description = "Frontend Cloud Run service name."
  value       = google_cloud_run_v2_service.frontend.name
}

output "frontend_url" {
  description = "Frontend Cloud Run service URI."
  value       = google_cloud_run_v2_service.frontend.uri
}

output "storage_bucket_name" {
  description = "GCS bucket for ticket attachments."
  value       = google_storage_bucket.attachments.name
}

output "secret_manager_external_database_url_id" {
  description = "Secret Manager secret id for the external database URL."
  value       = google_secret_manager_secret.external_database_url.secret_id
}

output "secret_manager_jwt_secret_id" {
  description = "Secret Manager secret id for the JWT secret."
  value       = google_secret_manager_secret.jwt_secret.secret_id
}

output "backend_service_account_email" {
  description = "Dedicated backend Cloud Run service account email."
  value       = google_service_account.backend.email
}

output "cloud_sql_instance_name" {
  description = "Managed Cloud SQL instance name (empty when enable_managed_db=false)."
  value       = var.enable_managed_db ? google_sql_database_instance.managed[0].name : ""
}

output "cloud_sql_public_ip" {
  description = "Managed Cloud SQL public IP (empty when enable_managed_db=false)."
  value       = var.enable_managed_db ? google_sql_database_instance.managed[0].public_ip_address : ""
}

output "connection_string_source" {
  description = "Where ConnectionStrings__DefaultConnection comes from: managed-cloud-sql, external-via-secret-manager, or external-secret-shell-empty-until-populated."
  value       = local.connection_string_source
}
