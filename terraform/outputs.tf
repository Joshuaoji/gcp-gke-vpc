output "vpc_name" {
  description = "VPC network name."
  value       = google_compute_network.vpc.name
}

output "gke_cluster_name" {
  description = "GKE cluster name."
  value       = google_container_cluster.primary.name
}

output "gke_cluster_endpoint" {
  description = "Private GKE control plane endpoint."
  value       = google_container_cluster.primary.private_cluster_config[0].private_endpoint
  sensitive   = true
}

output "internal_load_balancer_ip" {
  description = "Internal IP address for the web tier load balancer."
  value       = google_compute_address.ilb_ip.address
}

output "cloudsql_private_ip" {
  description = "Cloud SQL private IP address."
  value       = google_sql_database_instance.postgres.private_ip_address
}

output "artifact_registry_url" {
  description = "Artifact Registry repository URL for pushing images."
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.app.repository_id}"
}

output "db_password_secret_id" {
  description = "Secret Manager secret ID for the database password."
  value       = google_secret_manager_secret.db_password.secret_id
}

output "ha_vpn_gateway_ip" {
  description = "HA VPN gateway interface IP for on-premises tunnel configuration."
  value       = google_compute_ha_vpn_gateway.corporate.vpn_interfaces[0].ip_address
}
