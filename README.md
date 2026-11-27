# CMS (Drupal) como infraestructura como código

Actividad 5 – IaC, CI/CD (Opción A: aplicación) y Observabilidad (Despliegue de Software, ITM)
Equipo: Isabella Bermúdez, Sofía Villa, Carolina Uribe

## Arquitectura

```
                    ┌────────────────────────── red docker "cms-net" ──────────────────────────┐
 Navegador ──8080─► │ Drupal 10 (Apache+PHP) ──► PostgreSQL 16   (BD relacional)               │
                    │          └──────────────► Redis 7          (caché en memoria)            │
 Navegador ──3000─► │ Grafana ──► Prometheus ──► cAdvisor | postgres-exporter | redis-exporter │
                    │                       └──► blackbox (sonda HTTP a Drupal)                │
                    └──────────────────────────────────────────────────────────────────────────┘
```

## Estructura

| Carpeta | Contenido |
|---|---|
| `infra/` | Terraform (provider `kreuzwerker/docker`): red, volúmenes, imágenes, contenedores |
| `app/` | Dockerfile de Drupal (PHP Redis, drush, módulo redis) |
| `monitoring/` | Prometheus, datasource y dashboard de Grafana (provisionados por IaC) |
| `scripts/` | `install-drupal.sh` (drush) y `smoke-test.sh` |
| `.github/workflows/` | Opción A: `app-pipeline.yml` (build, test y publicación de la imagen en GHCR) |

## Requisitos

- Docker Desktop (o Docker Engine) funcionando
- Terraform >= 1.5
- Git y una cuenta gratuita de GitHub
- En Windows: ejecutar los scripts `.sh` desde Git Bash o WSL

## Ejecución

```bash
cd infra
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan

cd ..
bash scripts/install-drupal.sh cms-drupal 'Admin_2026!'
bash scripts/smoke-test.sh
```

Windows con Docker Desktop: crear `infra/terraform.tfvars` con
`docker_host = "npipe:////./pipe/docker_engine"`.

URLs: Drupal http://localhost:8080 · Grafana http://localhost:3000 (admin / `grafana_pass_academico`) · Prometheus http://localhost:9090

Destruir todo: `cd infra && terraform destroy`

## Notas

- cAdvisor monta rutas del host Linux. En Docker Desktop (Windows/Mac) algunas métricas de contenedores pueden salir incompletas; el resto del stack funciona igual.
- Las claves por defecto son solo para fines académicos. Para otro uso, pasarlas con `TF_VAR_db_password`.
# drupal_terraform
