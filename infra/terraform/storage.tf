# GCS bucket for ticket attachments. Uniform bucket-level access (IAM-only,
# no ACLs) and public access prevention enforced; app access via IAM comes
# in a later step. Empty bucket — no data is seeded by Terraform.
resource "google_storage_bucket" "attachments" {
  name     = local.bucket_name
  location = var.gcp_region

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  storage_class               = "STANDARD"

  # Guard against accidental loss of attachments on destroy.
  force_destroy = false

  versioning {
    enabled = true
  }

  labels = local.common_labels
}
