variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "region" {
  description = "Primary GCP region."
  type        = string
  default     = "us-central1"
}

variable "zones" {
  description = "Zones for regional HA (minimum two)."
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b"]
}

variable "environment" {
  description = "Environment name used for resource naming."
  type        = string
  default     = "prod"
}

variable "corporate_cidr_ranges" {
  description = "Corporate network CIDR ranges allowed to reach internal services."
  type        = list(string)
}

variable "vpc_cidr" {
  description = "Primary VPC CIDR block."
  type        = string
  default     = "10.0.0.0/16"
}

variable "gke_node_cidr" {
  description = "Primary subnet CIDR for GKE nodes."
  type        = string
  default     = "10.0.0.0/20"
}

variable "gke_pod_cidr" {
  description = "Secondary range CIDR for GKE pods."
  type        = string
  default     = "10.4.0.0/14"
}

variable "gke_service_cidr" {
  description = "Secondary range CIDR for GKE services."
  type        = string
  default     = "10.8.0.0/20"
}

variable "cloudsql_peering_cidr" {
  description = "Allocated range for Cloud SQL private service connection."
  type        = string
  default     = "10.0.16.0/24"
}

variable "proxy_only_subnet_cidr" {
  description = "Proxy-only subnet CIDR for the internal HTTP(S) load balancer."
  type        = string
  default     = "10.0.17.0/26"
}

variable "gke_min_node_count" {
  description = "Minimum nodes per zone in the default node pool."
  type        = number
  default     = 1
}

variable "gke_max_node_count" {
  description = "Maximum nodes per zone in the default node pool."
  type        = number
  default     = 5
}

variable "gke_machine_type" {
  description = "Machine type for GKE worker nodes."
  type        = string
  default     = "e2-standard-4"
}

variable "cloudsql_tier" {
  description = "Cloud SQL machine tier."
  type        = string
  default     = "db-custom-2-7680"
}

variable "cloudsql_disk_size_gb" {
  description = "Cloud SQL disk size in GB."
  type        = number
  default     = 50
}

variable "cloudsql_database_name" {
  description = "Application database name."
  type        = string
  default     = "appdb"
}

variable "cloudsql_database_user" {
  description = "Application database user."
  type        = string
  default     = "appuser"
}

variable "web_tier_image" {
  description = "Container image for the web tier."
  type        = string
}

variable "app_tier_image" {
  description = "Container image for the app tier."
  type        = string
}

variable "vpn_shared_secret" {
  description = "Pre-shared key for HA VPN tunnels to the corporate network."
  type        = string
  sensitive   = true
}

variable "on_prem_vpn_gateway_ip" {
  description = "Public IP of the on-premises VPN gateway."
  type        = string
}

variable "on_prem_bgp_asn" {
  description = "BGP ASN of the on-premises router."
  type        = number
  default     = 65001
}

variable "gcp_bgp_asn" {
  description = "BGP ASN for the Cloud Router."
  type        = number
  default     = 64514
}
