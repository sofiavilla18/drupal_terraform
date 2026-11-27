#!/usr/bin/env bash
# Instala Drupal automáticamente (drush) y activa la caché en Redis.
# Uso: ./scripts/install-drupal.sh [contenedor] [clave_admin]
set -euo pipefail

CONTAINER="${1:-cms-drupal}"
ADMIN_PASS="${2:-Admin_2026!}"
DB_NAME="${DB_NAME:-drupal}"
DB_USER="${DB_USER:-drupal}"
DB_PASSWORD="${DB_PASSWORD:-drupal_pass_academico}"

echo ">> Esperando a que PostgreSQL esté saludable..."
for i in $(seq 1 30); do
  status=$(docker inspect -f '{{.State.Health.Status}}' cms-postgres 2>/dev/null || echo "starting")
  [ "$status" = "healthy" ] && break
  sleep 3
done

echo ">> Ejecutando drush site:install (PostgreSQL)..."
docker exec -u www-data "$CONTAINER" drush site:install standard \
  --db-url="pgsql://${DB_USER}:${DB_PASSWORD}@postgres:5432/${DB_NAME}" \
  --site-name="CMS Drupal - Despliegue de Software" \
  --account-name=admin --account-pass="$ADMIN_PASS" \
  --yes

echo ">> Configurando caché en Redis..."
docker exec "$CONTAINER" bash -c 'chmod u+w /opt/drupal/web/sites/default/settings.php && cat >> /opt/drupal/web/sites/default/settings.php <<EOF

\$settings["redis.connection"]["interface"] = "PhpRedis";
\$settings["redis.connection"]["host"] = getenv("REDIS_HOST") ?: "redis";
\$settings["cache"]["default"] = "cache.backend.redis";
\$settings["container_yamls"][] = "/opt/drupal/web/modules/contrib/redis/example.services.yml";
\$settings["trusted_host_patterns"] = ["^.*\$"];
EOF'

docker exec -u www-data "$CONTAINER" drush en redis --yes
docker exec -u www-data "$CONTAINER" drush cache:rebuild

echo ">> Listo. Usuario: admin  Clave: ${ADMIN_PASS}"
