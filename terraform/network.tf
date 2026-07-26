resource "google_compute_network" "vpc" {
  name                    = "${local.name_prefix}-vpc"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
  depends_on = [google_project_service.required]
}

resource "google_compute_subnetwork" "gke" {
  name          = "${local.name_prefix}-gke"
  ip_cidr_range = var.gke_node_cidr
  region        = var.region
  network       = google_compute_network.vpc.id

  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.gke_pod_cidr
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.gke_service_cidr
  }
}

resource "google_compute_subnetwork" "proxy_only" {
  name          = "${local.name_prefix}-proxy-only"
  ip_cidr_range = var.proxy_only_subnet_cidr
  region        = var.region
  network       = google_compute_network.vpc.id
  purpose       = "REGIONAL_MANAGED_PROXY"
  role          = "ACTIVE"
}

resource "google_compute_router" "router" {
  name    = "${local.name_prefix}-router"
  region  = var.region
  network = google_compute_network.vpc.id

  bgp {
    asn = var.gcp_bgp_asn
  }
}

# Outbound internet for private nodes (patching, non-GCP dependencies).
# Google APIs are reached via Private Google Access on the GKE subnet.
resource "google_compute_router_nat" "nat" {
  name                               = "${local.name_prefix}-nat"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.gke.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

resource "google_compute_global_address" "cloudsql_peering" {
  name          = "${local.name_prefix}-cloudsql-peering"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = tonumber(split("/", var.cloudsql_peering_cidr)[1])
  address       = split("/", var.cloudsql_peering_cidr)[0]
  network       = google_compute_network.vpc.id
}

resource "google_service_networking_connection" "cloudsql" {
  network                 = google_compute_network.vpc.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.cloudsql_peering.name]
}

resource "google_compute_firewall" "allow_corporate_to_ilb" {
  name    = "${local.name_prefix}-allow-corporate-ilb"
  network = google_compute_network.vpc.name

  direction = "INGRESS"
  priority  = 1000

  source_ranges = var.corporate_cidr_ranges
  target_tags   = ["gke-node"]

  allow {
    protocol = "tcp"
    ports    = ["80", "443", "8080"]
  }
}

resource "google_compute_firewall" "allow_gke_internal" {
  name    = "${local.name_prefix}-allow-gke-internal"
  network = google_compute_network.vpc.name

  direction = "INGRESS"
  priority  = 1000

  source_ranges = [var.gke_pod_cidr, var.gke_service_cidr, var.gke_node_cidr]
  target_tags   = ["gke-node"]

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "deny_all_ingress" {
  name     = "${local.name_prefix}-deny-all-ingress"
  network  = google_compute_network.vpc.name
  priority = 65534

  direction = "INGRESS"

  deny {
    protocol = "all"
  }

  source_ranges = ["0.0.0.0/0"]
}
