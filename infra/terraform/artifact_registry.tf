# Artifact Registry repository for the container images
# (Sub-atividade 4's deploy.yml pushes here; Cloud Run pulls from it).
resource "google_artifact_registry_repository" "servicedesk" {
  location      = var.gcp_region
  repository_id = var.artifact_registry_repository
  format        = "DOCKER"
  description   = "Service Desk container images (backend/frontend)"

  labels = local.common_labels
}
