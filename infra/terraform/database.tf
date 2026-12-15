# Managed Cloud SQL PostgreSQL — ONLY when enable_managed_db = true.
# Default (false) uses an external database via Secret Manager (see
# secrets.tf) — zero database cost, which is the Fase 3 demo default.
# PostgreSQL 16 mirrors docker-compose.yml (postgres:16-alpine).

resource "google_sql_database_instance" "managed" {
  count = var.enable_managed_db ? 1 : 0

  name             = "${local.name_prefix}-pg"
  database_version = "POSTGRES_16"
  region           = var.gcp_region

  # Demo-friendly (Fases 1-2 precedent): allow destroy/recreate of this
  # throwaway instance. Set var.db_deletion_protection=true for non-dev use.
  deletion_protection = var.db_deletion_protection

  settings {
    # Smallest shared-core tier accepted for PostgreSQL.
    tier = var.db_tier

    # Minimal disk for the demo database.
    disk_size = 10

    location_preference {
      zone = var.gcp_zone
    }

    # Pragmatic Fase 3 default (same caveat as Fases 1-2): Cloud Run has no
    # VPC connector here and egress IPs vary, so the instance is publicly
    # reachable behind this rule. TODO: restrict (VPC connector + private
    # services access / explicit CIDRs) before any non-dev use. Do NOT reuse
    # the 0.0.0.0/0 rule outside a throwaway dev environment.
    ip_configuration {
      ipv4_enabled = true

      authorized_networks {
        name  = "allow-all-fase3-dev-only"
        value = "0.0.0.0/0"
      }
    }
  }
}

resource "google_sql_database" "servicedesk" {
  count = var.enable_managed_db ? 1 : 0

  name     = var.db_name
  instance = google_sql_database_instance.managed[0].name
}

resource "google_sql_user" "servicedesk" {
  count = var.enable_managed_db ? 1 : 0

  name     = var.db_username
  instance = google_sql_database_instance.managed[0].name
  password = var.db_password
}
