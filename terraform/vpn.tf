resource "google_compute_ha_vpn_gateway" "corporate" {
  name    = "${local.name_prefix}-ha-vpn"
  network = google_compute_network.vpc.id
  region  = var.region
}

resource "google_compute_external_vpn_gateway" "on_prem" {
  name            = "${local.name_prefix}-on-prem-gw"
  redundancy_type = "SINGLE_IP_INTERNALLY_REDUNDANT"

  interface {
    id         = 0
    ip_address = var.on_prem_vpn_gateway_ip
  }
}

resource "google_compute_vpn_tunnel" "tunnel_0" {
  name                            = "${local.name_prefix}-tunnel-0"
  region                          = var.region
  vpn_gateway                     = google_compute_ha_vpn_gateway.corporate.id
  peer_external_gateway           = google_compute_external_vpn_gateway.on_prem.id
  peer_external_gateway_interface = 0
  shared_secret                   = var.vpn_shared_secret
  router                          = google_compute_router.router.name
  vpn_gateway_interface           = 0

  depends_on = [
    google_compute_ha_vpn_gateway.corporate,
    google_compute_external_vpn_gateway.on_prem,
  ]
}

resource "google_compute_router_interface" "vpn_interface" {
  name       = "${local.name_prefix}-vpn-if0"
  router     = google_compute_router.router.name
  region     = var.region
  ip_range   = "169.254.0.1/30"
  vpn_tunnel = google_compute_vpn_tunnel.tunnel_0.name
}

resource "google_compute_router_peer" "vpn_peer" {
  name                      = "${local.name_prefix}-vpn-peer"
  router                    = google_compute_router.router.name
  region                    = var.region
  peer_ip_address           = "169.254.0.2"
  peer_asn                  = var.on_prem_bgp_asn
  advertised_route_priority = 100
  interface                 = google_compute_router_interface.vpn_interface.name
}
