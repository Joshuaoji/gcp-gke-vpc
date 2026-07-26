resource "kubernetes_namespace" "web" {
  metadata {
    name = "web"
    labels = {
      tier = "web"
    }
  }

  depends_on = [google_container_node_pool.primary]
}

resource "kubernetes_namespace" "app" {
  metadata {
    name = "app"
    labels = {
      tier = "app"
    }
  }

  depends_on = [google_container_node_pool.primary]
}

resource "kubernetes_service_account" "app_tier" {
  metadata {
    name      = "app-tier"
    namespace = kubernetes_namespace.app.metadata[0].name
    annotations = {
      "iam.gke.io/gcp-service-account" = google_service_account.app_tier.email
    }
  }
}

resource "google_service_account_iam_member" "app_tier_workload_identity" {
  service_account_id = google_service_account.app_tier.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${kubernetes_namespace.app.metadata[0].name}/${kubernetes_service_account.app_tier.metadata[0].name}]"
}

resource "kubernetes_config_map" "app_tier" {
  metadata {
    name      = "app-tier-config"
    namespace = kubernetes_namespace.app.metadata[0].name
  }

  data = {
    DB_HOST = google_sql_database_instance.postgres.private_ip_address
    DB_NAME = var.cloudsql_database_name
    DB_USER = var.cloudsql_database_user
    DB_PORT = "5432"
  }
}

resource "kubernetes_deployment" "app_tier" {
  metadata {
    name      = "app-tier"
    namespace = kubernetes_namespace.app.metadata[0].name
    labels = {
      app  = "app-tier"
      tier = "app"
    }
  }

  spec {
    replicas = 2

    selector {
      match_labels = {
        app = "app-tier"
      }
    }

    template {
      metadata {
        labels = {
          app  = "app-tier"
          tier = "app"
        }
      }

      spec {
        service_account_name = kubernetes_service_account.app_tier.metadata[0].name

        container {
          name  = "app"
          image = var.app_tier_image

          port {
            container_port = 8080
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map.app_tier.metadata[0].name
            }
          }

          env {
            name = "DB_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.db_password.metadata[0].name
                key  = "password"
              }
            }
          }

          resources {
            requests = {
              cpu    = "250m"
              memory = "512Mi"
            }
            limits = {
              cpu    = "1000m"
              memory = "1Gi"
            }
          }

          liveness_probe {
            http_get {
              path = "/healthz"
              port = 8080
            }
            initial_delay_seconds = 30
          }

          readiness_probe {
            http_get {
              path = "/ready"
              port = 8080
            }
            initial_delay_seconds = 10
          }
        }
      }
    }
  }
}

resource "kubernetes_secret" "db_password" {
  metadata {
    name      = "db-credentials"
    namespace = kubernetes_namespace.app.metadata[0].name
  }

  data = {
    password = random_password.db_password.result
  }

  type = "Opaque"
}

resource "kubernetes_service" "app_tier" {
  metadata {
    name      = "app-tier"
    namespace = kubernetes_namespace.app.metadata[0].name
    labels = {
      app = "app-tier"
    }
  }

  spec {
    selector = {
      app = "app-tier"
    }

    port {
      port        = 8080
      target_port = 8080
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_deployment" "web_tier" {
  metadata {
    name      = "web-tier"
    namespace = kubernetes_namespace.web.metadata[0].name
    labels = {
      app  = "web-tier"
      tier = "web"
    }
  }

  spec {
    replicas = 2

    selector {
      match_labels = {
        app = "web-tier"
      }
    }

    template {
      metadata {
        labels = {
          app  = "web-tier"
          tier = "web"
        }
      }

      spec {
        container {
          name  = "web"
          image = var.web_tier_image

          port {
            container_port = 80
          }

          env {
            name  = "APP_TIER_URL"
            value = "http://${kubernetes_service.app_tier.metadata[0].name}.${kubernetes_namespace.app.metadata[0].name}.svc.cluster.local:8080"
          }

          resources {
            requests = {
              cpu    = "100m"
              memory = "128Mi"
            }
            limits = {
              cpu    = "500m"
              memory = "256Mi"
            }
          }

          liveness_probe {
            http_get {
              path = "/"
              port = 80
            }
          }

          readiness_probe {
            http_get {
              path = "/"
              port = 80
            }
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "web_tier" {
  metadata {
    name      = "web-tier"
    namespace = kubernetes_namespace.web.metadata[0].name
    labels = {
      app = "web-tier"
    }
  }

  spec {
    selector = {
      app = "web-tier"
    }

    port {
      port        = 80
      target_port = 80
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_ingress_v1" "web_internal" {
  metadata {
    name      = "web-internal"
    namespace = kubernetes_namespace.web.metadata[0].name
    annotations = {
      "kubernetes.io/ingress.class"                 = "gce-internal"
      "kubernetes.io/ingress.regional-static-ip-name" = google_compute_address.ilb_ip.name
    }
  }

  spec {
    default_backend {
      service {
        name = kubernetes_service.web_tier.metadata[0].name
        port {
          number = 80
        }
      }
    }
  }

  depends_on = [google_compute_subnetwork.proxy_only]
}

resource "google_compute_address" "ilb_ip" {
  name         = "${local.name_prefix}-ilb-ip"
  region       = var.region
  address_type = "INTERNAL"
  subnetwork   = google_compute_subnetwork.gke.id
}

resource "kubernetes_horizontal_pod_autoscaler_v2" "web_tier" {
  metadata {
    name      = "web-tier"
    namespace = kubernetes_namespace.web.metadata[0].name
  }

  spec {
    scale_target_ref {
      api_version = "apps/v1"
      kind        = "Deployment"
      name        = kubernetes_deployment.web_tier.metadata[0].name
    }

    min_replicas = 2
    max_replicas = 10

    metric {
      type = "Resource"
      resource {
        name = "cpu"
        target {
          type                = "Utilization"
          average_utilization = 70
        }
      }
    }
  }
}

resource "kubernetes_horizontal_pod_autoscaler_v2" "app_tier" {
  metadata {
    name      = "app-tier"
    namespace = kubernetes_namespace.app.metadata[0].name
  }

  spec {
    scale_target_ref {
      api_version = "apps/v1"
      kind        = "Deployment"
      name        = kubernetes_deployment.app_tier.metadata[0].name
    }

    min_replicas = 2
    max_replicas = 10

    metric {
      type = "Resource"
      resource {
        name = "cpu"
        target {
          type                = "Utilization"
          average_utilization = 70
        }
      }
    }
  }
}
