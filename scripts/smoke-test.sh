#!/usr/bin/env bash
# Pruebas de humo: verifica que todos los servicios respondan.
set -euo pipefail

check() {
  local name="$1" url="$2" tries="${3:-30}"
  for i in $(seq 1 "$tries"); do
    code=$(curl -s -o /dev/null -w '%{http_code}' "$url" || true)
    if [[ "$code" =~ ^(200|301|302|303)$ ]]; then
      echo "OK   $name ($url) -> HTTP $code"
      return 0
    fi
    sleep 4
  done
  echo "FAIL $name ($url) -> HTTP $code"
  return 1
}

check "Drupal"     "http://localhost:8080/user/login"
check "Prometheus" "http://localhost:9090/-/ready"
check "Grafana"    "http://localhost:3000/api/health"

echo ">> Targets de Prometheus:"
curl -s "http://localhost:9090/api/v1/targets" | python3 -c "
import sys, json
d = json.load(sys.stdin)
bad = 0
for t in d['data']['activeTargets']:
    print(f\"  {t['labels']['job']:<12} {t['health']}\")
    bad += t['health'] != 'up'
sys.exit(1 if bad else 0)
"
echo ">> Todo en orden"
