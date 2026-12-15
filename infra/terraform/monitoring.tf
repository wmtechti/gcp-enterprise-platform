# Uptime check on the backend Cloud Run service + a minimal alert policy.
#
# var.uptime_check_host is a placeholder ("example.com") until the first
# apply exposes the real Cloud Run URI; replace it (host only, no https://)
# via tfvars/TF_VAR_uptime_check_host. The backend serves /health (see
# docker-compose validation in Sub-atividade 2).
resource "google_monitoring_uptime_check_config" "backend" {
  display_name = "${local.name_prefix}-backend-uptime"
  timeout      = "10s"
  period       = "300s"

  http_check {
    path           = "/health"
    port           = 443
    use_ssl        = true
    request_method = "GET"
  }

  monitored_resource {
    type = "uptime_url"

    labels = {
      project_id = var.gcp_project_id
      host       = var.uptime_check_host
    }
  }
}

# Minimal alert: fires when the uptime check fails for a full 5-minute window.
# Notification channels are intentionally left out (Sub-atividade 4 / later):
# the policy exists so the condition is monitored from day one.
resource "google_monitoring_alert_policy" "backend_uptime" {
  display_name = "${local.name_prefix}-backend-uptime-failed"
  combiner     = "OR"
  enabled      = true

  conditions {
    display_name = "Uptime check failed"

    condition_threshold {
      filter          = "metric.type=\"monitoring.googleapis.com/uptime_check/check_passed\" AND resource.type=\"uptime_url\" AND metric.labels.check_id=\"${google_monitoring_uptime_check_config.backend.uptime_check_id}\""
      comparison      = "COMPARISON_GT"
      threshold_value = 1
      duration        = "300s"

      aggregations {
        alignment_period   = "300s"
        per_series_aligner = "ALIGN_COUNT_FALSE"
      }
    }
  }
}
