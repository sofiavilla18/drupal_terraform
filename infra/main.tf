locals {
  monitoring_dir = abspath("${path.module}/../monitoring")
  app_dir        = abspath("${path.module}/../app")
}

# ---------------------------------------------------------------------------
# Red y volúmenes
# ---------------------------------------------------------------------------
resource "docker_network" "cms" {
  name = "${var.project_name}-net"
}

resource "docker_volume" "pgdata" {
  name = "${var.project_name}-pgdata"
}

resource "docker_volume" "drupal_files" {
  name = "${var.project_name}-drupal-files"
}

resource "docker_volume" "prometheus_data" {
  name = "${var.project_name}-prometheus-data"
}

resource "docker_volume" "grafana_data" {
  name = "${var.project_name}-grafana-data"
}

# ---------------------------------------------------------------------------
# Imágenes
# ---------------------------------------------------------------------------
resource "docker_image" "drupal" {
  name = "${var.project_name}-drupal:${var.app_version}"

  build {
    context = local.app_dir
  }

  # Reconstruye la imagen si cambia algún archivo de ../app
  triggers = {
    dir_sha1 = sha1(join("", [for f in fileset(local.app_dir, "**") : filesha1("${local.app_dir}/${f}")]))
  }
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_image" "prometheus" {
  name         = "prom/prometheus:v2.54.1"
  keep_locally = true
}

resource "docker_image" "grafana" {
  name         = "grafana/grafana:11.2.0"
  keep_locally = true
}

resource "docker_image" "cadvisor" {
  name         = "gcr.io/cadvisor/cadvisor:v0.49.1"
  keep_locally = true
}

resource "docker_image" "postgres_exporter" {
  name         = "quay.io/prometheuscommunity/postgres-exporter:v0.15.0"
  keep_locally = true
}

resource "docker_image" "redis_exporter" {
  name         = "oliver006/redis_exporter:v1.62.0"
  keep_locally = true
}

resource "docker_image" "blackbox" {
  name         = "prom/blackbox-exporter:v0.25.0"
  keep_locally = true
}

# ---------------------------------------------------------------------------
# Capa de datos: PostgreSQL (relacional) y Redis (en memoria)
# ---------------------------------------------------------------------------
resource "docker_container" "postgres" {
  name    = "${var.project_name}-postgres"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["postgres"]
  }

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U ${var.db_user} -d ${var.db_name}"]
    interval = "10s"
    timeout  = "5s"
    retries  = 5
  }
}

resource "docker_container" "redis" {
  name    = "${var.project_name}-redis"
  image   = docker_image.redis.image_id
  restart = "unless-stopped"
  command = ["redis-server", "--maxmemory", "128mb", "--maxmemory-policy", "allkeys-lru"]

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["redis"]
  }

  healthcheck {
    test     = ["CMD", "redis-cli", "ping"]
    interval = "10s"
    timeout  = "3s"
    retries  = 5
  }
}

# ---------------------------------------------------------------------------
# Aplicación: Drupal 10 (Apache + PHP) con caché en Redis
# ---------------------------------------------------------------------------
resource "docker_container" "drupal" {
  name    = "${var.project_name}-drupal"
  image   = docker_image.drupal.image_id
  restart = "unless-stopped"

  env = [
    "DB_HOST=postgres",
    "DB_NAME=${var.db_name}",
    "DB_USER=${var.db_user}",
    "DB_PASSWORD=${var.db_password}",
    "REDIS_HOST=redis",
  ]

  ports {
    internal = 80
    external = var.drupal_port
  }

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["drupal"]
  }

  volumes {
    volume_name    = docker_volume.drupal_files.name
    container_path = "/opt/drupal/web/sites/default/files"
  }

  depends_on = [
    docker_container.postgres,
    docker_container.redis,
  ]
}

# ---------------------------------------------------------------------------
# Observabilidad como código
# ---------------------------------------------------------------------------
resource "docker_container" "postgres_exporter" {
  name    = "${var.project_name}-postgres-exporter"
  image   = docker_image.postgres_exporter.image_id
  restart = "unless-stopped"

  env = [
    "DATA_SOURCE_NAME=postgresql://${var.db_user}:${var.db_password}@postgres:5432/${var.db_name}?sslmode=disable",
  ]

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["postgres-exporter"]
  }

  depends_on = [docker_container.postgres]
}

resource "docker_container" "redis_exporter" {
  name    = "${var.project_name}-redis-exporter"
  image   = docker_image.redis_exporter.image_id
  restart = "unless-stopped"

  env = ["REDIS_ADDR=redis://redis:6379"]

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["redis-exporter"]
  }

  depends_on = [docker_container.redis]
}

resource "docker_container" "blackbox" {
  name    = "${var.project_name}-blackbox"
  image   = docker_image.blackbox.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["blackbox"]
  }
}

resource "docker_container" "cadvisor" {
  name    = "${var.project_name}-cadvisor"
  image   = docker_image.cadvisor.image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["cadvisor"]
  }

  volumes {
    host_path      = "/"
    container_path = "/rootfs"
    read_only      = true
  }
  volumes {
    host_path      = "/var/run"
    container_path = "/var/run"
    read_only      = true
  }
  volumes {
    host_path      = "/sys"
    container_path = "/sys"
    read_only      = true
  }
  volumes {
    host_path      = "/var/lib/docker"
    container_path = "/var/lib/docker"
    read_only      = true
  }
}

resource "docker_container" "prometheus" {
  name    = "${var.project_name}-prometheus"
  image   = docker_image.prometheus.image_id
  restart = "unless-stopped"

  ports {
    internal = 9090
    external = var.prometheus_port
  }

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["prometheus"]
  }

  volumes {
    host_path      = "${local.monitoring_dir}/prometheus.yml"
    container_path = "/etc/prometheus/prometheus.yml"
    read_only      = true
  }
  volumes {
    volume_name    = docker_volume.prometheus_data.name
    container_path = "/prometheus"
  }

  # Si cambia la configuración, se recrea el contenedor
  labels {
    label = "config-sha1"
    value = filesha1("${local.monitoring_dir}/prometheus.yml")
  }

  depends_on = [
    docker_container.cadvisor,
    docker_container.postgres_exporter,
    docker_container.redis_exporter,
    docker_container.blackbox,
  ]
}

resource "docker_container" "grafana" {
  name    = "${var.project_name}-grafana"
  image   = docker_image.grafana.image_id
  restart = "unless-stopped"

  env = [
    "GF_SECURITY_ADMIN_USER=admin",
    "GF_SECURITY_ADMIN_PASSWORD=${var.grafana_admin_password}",
    "GF_USERS_ALLOW_SIGN_UP=false",
  ]

  ports {
    internal = 3000
    external = var.grafana_port
  }

  networks_advanced {
    name    = docker_network.cms.name
    aliases = ["grafana"]
  }

  volumes {
    volume_name    = docker_volume.grafana_data.name
    container_path = "/var/lib/grafana"
  }
  volumes {
    host_path      = "${local.monitoring_dir}/grafana/provisioning"
    container_path = "/etc/grafana/provisioning"
    read_only      = true
  }
  volumes {
    host_path      = "${local.monitoring_dir}/grafana/dashboards"
    container_path = "/var/lib/grafana/dashboards"
    read_only      = true
  }

  depends_on = [docker_container.prometheus]
}
