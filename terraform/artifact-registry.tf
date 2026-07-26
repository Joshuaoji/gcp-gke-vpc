resource "google_artifact_registry_repository" "app" {
  location      = var.region
  repository_id = "${local.name_prefix}-images"
  description   = "Private container images for the internal 3-tier application"
  format        = "DOCKER"

  labels = local.common_labels

  cleanup_policies {
    id     = "keep-recent"
    action = "KEEP"

    most_recent_versions {
      keep_count = 10
    }
  }
}
