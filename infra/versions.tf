terraform {
  required_version = ">= 1.5.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

# Provider Docker: crea todos los recursos sobre el motor Docker local
# (o el del runner de GitHub Actions). No requiere cuentas de nube pagas.
provider "docker" {
  host = var.docker_host
}
