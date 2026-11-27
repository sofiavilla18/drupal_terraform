output "drupal_url" {
  description = "URL del sitio Drupal"
  value       = "http://localhost:${var.drupal_port}"
}

output "grafana_url" {
  description = "URL de Grafana (usuario: admin)"
  value       = "http://localhost:${var.grafana_port}"
}

output "prometheus_url" {
  description = "URL de Prometheus"
  value       = "http://localhost:${var.prometheus_port}"
}

output "containers" {
  description = "Contenedores creados"
  value = [
    docker_container.drupal.name,
    docker_container.postgres.name,
    docker_container.redis.name,
    docker_container.prometheus.name,
    docker_container.grafana.name,
    docker_container.cadvisor.name,
    docker_container.postgres_exporter.name,
    docker_container.redis_exporter.name,
    docker_container.blackbox.name,
  ]
}
