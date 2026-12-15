# Cloud Run v2 services (backend + frontend), scale-to-zero.
#
# Ports mirror the Dockerfiles/compose (verified in Sub-atividade 2):
# - backend:  EXPOSE 8080 (ASPNETCORE_URLS=http://+:8080), compose 5000:8080
# - frontend: EXPOSE 80 in frontend/Dockerfile + listen 80 in nginx.conf,
#             compose 5173:80
#
# Cost: min_instance_count = 0 so idle services scale to zero; max is capped
# by var.cloud_run_max_instance_count (default 1) for this demo.

# Dedicated service account for the backend (least scope: only Secret Manager
# accessor on the two secrets below, see secrets.tf). The frontend serves
# static files and needs no secret access, so it keeps the default compute
# service account.
resource "google_service_account" "backend" {
  account_id   = "servicedesk-backend"
  display_name = "Service Desk backend (Cloud Run)"
  description  = "Runtime identity of the backend Cloud Run service; granted secretmanager.secretAccessor on the Service Desk secrets only."
}

resource "google_cloud_run_v2_service" "backend" {
  name     = var.backend_service_name
  location = var.gcp_region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.backend.email

    scaling {
      min_instance_count = 0
      max_instance_count = var.cloud_run_max_instance_count
    }

    containers {
      image = local.backend_image_full

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = var.backend_cpu
          memory = var.backend_memory
        }
      }

      env {
        name  = "ASPNETCORE_ENVIRONMENT"
        value = "Production"
      }

      env {
        name  = "ASPNETCORE_URLS"
        value = "http://+:8080"
      }

      env {
        name  = "Jwt__Issuer"
        value = var.jwt_issuer
      }

      env {
        name  = "Jwt__Audience"
        value = var.jwt_audience
      }

      # ConnectionStrings__DefaultConnection is the key the app actually reads
      # (Program.cs GetConnectionString("DefaultConnection")); the value comes
      # from Secret Manager (external DB by default, managed Cloud SQL when
      # enable_managed_db=true — see locals in main.tf / database.tf).
      env {
        name = "ConnectionStrings__DefaultConnection"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.external_database_url.secret_id
            version = "latest"
          }
        }
      }

      env {
        name = "Jwt__Secret"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.jwt_secret.secret_id
            version = "latest"
          }
        }
      }
    }
  }

  labels = local.common_labels

  depends_on = [
    google_secret_manager_secret_iam_member.backend_database_url,
    google_secret_manager_secret_iam_member.backend_jwt_secret,
  ]
}

# Frontend: nginx serving the React build. VITE_API_BASE_URL is baked at
# image build time (frontend/Dockerfile ARG), so Sub-atividade 4 must build
# this image against the backend Cloud Run URL — no runtime env needed here.
resource "google_cloud_run_v2_service" "frontend" {
  name     = var.frontend_service_name
  location = var.gcp_region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    scaling {
      min_instance_count = 0
      max_instance_count = var.cloud_run_max_instance_count
    }

    containers {
      image = local.frontend_image_full

      ports {
        container_port = 80
      }

      resources {
        limits = {
          cpu    = var.frontend_cpu
          memory = var.frontend_memory
        }
      }
    }
  }

  labels = local.common_labels
}
