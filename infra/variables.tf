variable "docker_host" {
  description = "Socket del motor Docker. En Docker Desktop (Windows) usar npipe:////./pipe/docker_engine"
  type        = string
  default     = "unix:///var/run/docker.sock"
}

variable "project_name" {
  description = "Prefijo para nombrar los recursos"
  type        = string
  default     = "cms"
}

variable "app_version" {
  description = "Tag de la imagen de Drupal construida a partir de ../app"
  type        = string
  default     = "1.0.0"
}

variable "drupal_port" {
  description = "Puerto del host donde se publica Drupal"
  type        = number
  default     = 8080
}

variable "grafana_port" {
  type    = number
  default = 3000
}

variable "prometheus_port" {
  type    = number
  default = 9090
}

variable "db_name" {
  type    = string
  default = "drupal"
}

variable "db_user" {
  type    = string
  default = "drupal"
}

variable "db_password" {
  description = "Clave de PostgreSQL. Para producción pasarla por TF_VAR_db_password o un gestor de secretos."
  type        = string
  sensitive   = true
  default     = "drupal_pass_academico"
}

variable "grafana_admin_password" {
  type      = string
  sensitive = true
  default   = "grafana_pass_academico"
}
