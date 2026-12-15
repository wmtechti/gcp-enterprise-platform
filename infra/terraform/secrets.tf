# Secret Manager secrets.
#
# SECURITY (do not weaken): no real secret value ever lives in this codebase.
# - Only the secret resources (shells) are always created. The
#   google_secret_manager_secret_version resources below are gated with
#   `count` on a non-empty sensitive var (or on enable_managed_db for the
#   database URL), exactly like Fases 1-2 (Key Vault / Secrets Manager), so an
#   apply with empty vars creates empty shells and values are populated later
#   via Secret Manager / GitHub Secrets (Sub-atividade 4), never via a
#   committed tfvars.
# - The backend Cloud Run service reads both secrets at runtime through its
#   dedicated service account (secretAccessor members below).

resource "google_secret_manager_secret" "external_database_url" {
  secret_id = "external-database-url"
  labels    = local.common_labels

  replication {
    auto {}
  }
}

# Written only when the external URL was supplied (default path) or when the
# managed Cloud SQL connection string can be built (enable_managed_db=true).
resource "google_secret_manager_secret_version" "external_database_url" {
  count = var.enable_managed_db || var.external_database_url != "" ? 1 : 0

  secret  = google_secret_manager_secret.external_database_url.id
  enabled = true

  secret_data = var.enable_managed_db ? local.managed_connection_string : var.external_database_url
}

resource "google_secret_manager_secret" "jwt_secret" {
  secret_id = "jwt-secret"
  labels    = local.common_labels

  replication {
    auto {}
  }
}

# Written only when var.jwt_secret is non-empty.
resource "google_secret_manager_secret_version" "jwt_secret" {
  count = local.jwt_secret_enabled ? 1 : 0

  secret  = google_secret_manager_secret.jwt_secret.id
  enabled = true

  secret_data = var.jwt_secret
}

# Least-privilege runtime access: the backend service account can read
# (get/access) these two secrets and nothing else.
resource "google_secret_manager_secret_iam_member" "backend_database_url" {
  secret_id = google_secret_manager_secret.external_database_url.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.backend.email}"
}

resource "google_secret_manager_secret_iam_member" "backend_jwt_secret" {
  secret_id = google_secret_manager_secret.jwt_secret.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.backend.email}"
}
