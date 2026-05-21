locals {
  nginx_conf = <<-NGINX
    upstream app {
        server 127.0.0.1:${var.app_port};
    }

    server {
        listen 80;
        server_name _;
        client_max_body_size 100m;

        error_page 404 /404.html;
        error_page 500 502 503 504 /50x.html;

        location = /50x.html {
            root /usr/share/nginx/html;
        }

        location / {
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $host;
            proxy_buffering off;
            proxy_request_buffering off;
            proxy_pass http://app;
        }
    }
  NGINX
}

# ── Namespace ─────────────────────────────────────────────────────────
resource "kubernetes_namespace_v1" "app" {
  count = var.create_namespace && var.namespace != "default" ? 1 : 0

  metadata {
    name   = var.namespace
    labels = var.labels
  }
}

# ── ConfigMap: App env vars ───────────────────────────────────────────
resource "kubernetes_config_map_v1" "app" {
  metadata {
    name      = "${var.app_name}-config"
    namespace = var.namespace
    labels    = var.labels
  }

  data = var.configmap_data

  depends_on = [kubernetes_namespace_v1.app]
}

# ── ConfigMap: NGINX sidecar config ───────────────────────────────────
resource "kubernetes_config_map_v1" "nginx" {
  metadata {
    name      = "${var.app_name}-nginx"
    namespace = var.namespace
    labels    = var.labels
  }

  data = {
    "default.conf" = local.nginx_conf
  }

  depends_on = [kubernetes_namespace_v1.app]
}

# ── App Deployment (nginx sidecar + app container) ────────────────────
resource "kubernetes_deployment_v1" "app" {
  wait_for_rollout = false

  metadata {
    name      = var.app_name
    namespace = var.namespace
    labels    = var.labels
  }

  spec {
    replicas = var.app_replicas

    selector {
      match_labels = {
        app  = var.app_name
        tier = "web"
      }
    }

    template {
      metadata {
        labels = merge(var.labels, {
          app  = var.app_name
          tier = "web"
        })
      }

      spec {
        # nginx sidecar
        container {
          name  = "nginx"
          image = var.nginx_image

          port {
            container_port = 80
          }

          volume_mount {
            name       = "nginx-config"
            mount_path = "/etc/nginx/conf.d"
          }

          resources {
            requests = {
              cpu    = "50m"
              memory = "64Mi"
            }
            limits = {
              cpu    = "200m"
              memory = "128Mi"
            }
          }
        }

        # app container
        container {
          name    = "app"
          image   = var.app_image
          command = length(var.app_command) > 0 ? var.app_command : null

          port {
            container_port = var.app_port
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.app.metadata[0].name
            }
          }

          resources {
            requests = {
              cpu    = var.cpu_request
              memory = var.memory_request
            }
            limits = {
              cpu    = var.cpu_limit
              memory = var.memory_limit
            }
          }
        }

        volume {
          name = "nginx-config"
          config_map {
            name = kubernetes_config_map_v1.nginx.metadata[0].name
          }
        }
      }
    }
  }

  depends_on = [kubernetes_config_map_v1.app, kubernetes_config_map_v1.nginx]
}

# ── Worker Deployment (sidekiq) ───────────────────────────────────────
resource "kubernetes_deployment_v1" "worker" {
  count            = var.worker_replicas > 0 ? 1 : 0
  wait_for_rollout = false

  metadata {
    name      = "${var.app_name}-worker"
    namespace = var.namespace
    labels    = var.labels
  }

  spec {
    replicas = var.worker_replicas

    selector {
      match_labels = {
        app  = var.app_name
        tier = "worker"
      }
    }

    template {
      metadata {
        labels = merge(var.labels, {
          app  = var.app_name
          tier = "worker"
        })
      }

      spec {
        container {
          name    = "worker"
          image   = var.app_image
          command = length(var.worker_command) > 0 ? var.worker_command : null

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.app.metadata[0].name
            }
          }

          resources {
            requests = {
              cpu    = var.cpu_request
              memory = var.memory_request
            }
            limits = {
              cpu    = var.cpu_limit
              memory = var.memory_limit
            }
          }
        }
      }
    }
  }

  depends_on = [kubernetes_config_map_v1.app]
}

# ── Service (ClusterIP → nginx sidecar :80) ──────────────────────────
resource "kubernetes_service_v1" "app" {
  metadata {
    name      = "${var.app_name}-svc"
    namespace = var.namespace
    labels    = var.labels
  }

  spec {
    type = "ClusterIP"

    selector = {
      app  = var.app_name
      tier = "web"
    }

    port {
      port        = 80
      target_port = 80
      protocol    = "TCP"
    }
  }

  depends_on = [kubernetes_namespace_v1.app]
}

# ── Ingress ───────────────────────────────────────────────────────────
resource "kubernetes_ingress_v1" "app" {
  count = var.ingress_enabled ? 1 : 0

  metadata {
    name      = "${var.app_name}-ingress"
    namespace = var.namespace
    labels    = var.labels
  }

  spec {
    ingress_class_name = "nginx"

    rule {
      host = var.ingress_host != "" ? var.ingress_host : null

      http {
        path {
          path      = "/"
          path_type = "Prefix"

          backend {
            service {
              name = kubernetes_service_v1.app.metadata[0].name
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}
