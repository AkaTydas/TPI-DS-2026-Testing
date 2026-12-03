#!/usr/bin/env bash
set -euo pipefail

KEYCLOAK_TOKEN_URL="http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/token"
KEYCLOAK_CLIENT_ID="m9-front"

CLIENTE1_ID="c1e00000-0000-4000-8000-000000000001"
CLIENTE2_ID="c1e00000-0000-4000-8000-000000000002"
CLIENTE3_ID="c1e00000-0000-4000-8000-000000000003"

echo "=== 1. Verificando salud de los 7 módulos reales ==="
check() {
  local name="$1"
  local url="$2"
  local code
  code=$(curl -s -o /dev/null -w "%{http_code}" "$url" || true)
  printf "  %-24s %-58s -> HTTP %s\n" "$name" "$url" "$code"
}

check "M1 Keycloak (OIDC)" "http://localhost:8080/realms/ds-2026-realm/.well-known/openid-configuration"
check "M2 Clientes (G1)" "http://localhost:8082/health"
check "M4 Ubicación (G14)" "http://localhost:8084/health/ready"
check "M5 Despacho (G4)" "http://localhost:8085/health/ready"
check "M7 Tarifas (G6)" "http://localhost:8087/health"
check "M8 Notif (G10)" "http://localhost:8088/api/v1/health"
check "M9 Reservas (G8 :8089)" "http://localhost:8089/health"
check "M9 Front OIDC (:5173)" "http://localhost:5173/config"
check "Grafana LGTM (OTel)" "http://localhost:3005/api/health"

echo ""
echo "=== 1b. Extendiendo vida de tokens en Keycloak M1 local (7200s / 2 hs) ==="
KEYCLOAK_ADMIN_TOKEN=$(curl -s -X POST "http://localhost:8080/realms/master/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password&client_id=admin-cli&username=${KEYCLOAK_ADMIN:-admin}&password=${KEYCLOAK_ADMIN_PASSWORD:-admin}" | \
  node -e 'try { const d = JSON.parse(require("fs").readFileSync(0,"utf8")); if (d.access_token) process.stdout.write(d.access_token); } catch {}' || true)
if [ -n "${KEYCLOAK_ADMIN_TOKEN}" ]; then
  KC_PUT_CODE=$(curl -s -o /dev/null -w "%{http_code}" -X PUT "http://localhost:8080/admin/realms/ds-2026-realm" \
    -H "Authorization: Bearer ${KEYCLOAK_ADMIN_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{"accessTokenLifespan":7200,"ssoSessionIdleTimeout":28800,"ssoSessionMaxLifespan":36000}' || true)
  echo "  Access Token Lifespan configurado en 7200s (2 hs) -> HTTP ${KC_PUT_CODE}"
else
  echo "  Aviso: no se pudo autenticar contra Keycloak admin-cli; se mantiene lifespan por defecto"
fi

echo ""
echo "=== 2. Obteniendo JWT RS256 reales desde M1 Keycloak (client_id=${KEYCLOAK_CLIENT_ID}) ==="
get_token() {
  local user="$1"
  local pass="$2"
  local resp
  resp=$(curl -s -X POST "$KEYCLOAK_TOKEN_URL" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=password&client_id=${KEYCLOAK_CLIENT_ID}&username=${user}&password=${pass}")
  node -e '
    const d = JSON.parse(process.argv[1]);
    if (!d.access_token) {
      console.error("Error pidiendo token a Keycloak:", d);
      process.exit(1);
    }
    process.stdout.write(d.access_token);
  ' "$resp"
}

TOKEN_CLIENTE1=$(get_token "cliente1" "cliente1-contrasena-de-desarrollo")
TOKEN_CLIENTE2=$(get_token "cliente2" "cliente2-contrasena-de-desarrollo")
TOKEN_CLIENTE3_BLOQUEADO=$(get_token "cliente3" "cliente3-contrasena-de-desarrollo")
TOKEN_OPERADOR1=$(get_token "operador1" "operador1-contrasena-de-desarrollo")
TOKEN_CONDUCTOR1=$(get_token "conductor1" "conductor1-contrasena-de-desarrollo")
echo "  Tokens RS256 obtenidos OK para: cliente1, cliente2, cliente3, operador1, conductor1"

echo ""
echo "=== 3. Creando perfiles de prueba en M2 (http://localhost:8082) ==="
echo -n "  cliente1 ACTIVO (${CLIENTE1_ID}): "
curl -s -o /dev/null -w "HTTP %{http_code}\n" -X POST "http://localhost:8082/api/v1/clientes" \
  -H "Authorization: Bearer ${TOKEN_CLIENTE1}" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: seed-m1-cliente1" \
  -d '{"nombre":"Cliente","apellido":"Uno","telefono":"+5493624111111"}'

echo -n "  cliente2 ACTIVO (${CLIENTE2_ID}): "
curl -s -o /dev/null -w "HTTP %{http_code}\n" -X POST "http://localhost:8082/api/v1/clientes" \
  -H "Authorization: Bearer ${TOKEN_CLIENTE2}" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: seed-m1-cliente2" \
  -d '{"nombre":"Cliente","apellido":"Dos","telefono":"+5493624222222"}'

echo -n "  cliente3 perfil (${CLIENTE3_ID}): "
curl -s -o /dev/null -w "HTTP %{http_code}\n" -X POST "http://localhost:8082/api/v1/clientes" \
  -H "Authorization: Bearer ${TOKEN_CLIENTE3_BLOQUEADO}" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: seed-m1-cliente3" \
  -d '{"nombre":"Cliente","apellido":"TresBloqueado","telefono":"+5493624333333"}'

echo -n "  Aplicando bloqueo administrativo a cliente3 en M2: "
curl -s -o /dev/null -w "HTTP %{http_code}\n" -X POST "http://localhost:8082/api/v1/clientes/${CLIENTE3_ID}/bloqueos" \
  -H "Authorization: Bearer ${TOKEN_OPERADOR1}" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: seed-m1-bloqueo-cliente3" \
  -d '{"motivo":"Bloqueo de prueba para test de integración M9 <-> M2 con M1 Keycloak"}'

echo ""
echo "=== 4. Registrando emails en agenda de M8 (http://localhost:8088 + UserContact) ==="
# Nota: el realm M1 actual no emite claim `email` en el cliente `m9-front`.
# Cargamos los correos del realm (cliente1@ejemplo.test, cliente2@ejemplo.test) en UserContact si m8-db está levantado.
if docker compose -f docker-compose.pruebas.yml exec -T m8-db psql -U postgres -d m8_db -c "
  INSERT INTO \"UserContact\" (\"userId\", \"role\", \"email\", \"source\", \"createdAt\", \"updatedAt\")
  VALUES
    ('${CLIENTE1_ID}', 'CLIENTE', 'cliente1@ejemplo.test', 'TOKEN', NOW(), NOW()),
    ('${CLIENTE2_ID}', 'CLIENTE', 'cliente2@ejemplo.test', 'TOKEN', NOW(), NOW()),
    ('c0d00000-0000-4000-8000-000000000001', 'CONDUCTOR', 'conductor1@ejemplo.test', 'TOKEN', NOW(), NOW())
  ON CONFLICT (\"userId\") DO UPDATE SET \"email\" = EXCLUDED.\"email\", \"updatedAt\" = NOW();
" >/dev/null 2>&1; then
  echo "  Agenda M8 (UserContact) poblada OK: cliente1@ejemplo.test, cliente2@ejemplo.test, conductor1@ejemplo.test"
else
  echo "  Aviso: no se pudo poblar UserContact vía docker compose exec m8-db"
fi

echo ""
echo "=== 5. Verificando reglas activas en M7 y obteniendo tokens M2M (grupo-04 / grupo-08) ==="
get_m2m_token() {
  local cid="$1"
  local secret="$2"
  curl -s -X POST "$KEYCLOAK_TOKEN_URL" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=client_credentials&client_id=${cid}&client_secret=${secret}" | \
    node -e 'const d = JSON.parse(require("fs").readFileSync(0, "utf8")); if (!d.access_token) { console.error("Error M2M:", d); process.exit(1); } process.stdout.write(d.access_token);'
}
TOKEN_M9_M2M=$(get_m2m_token "grupo-08" "a57e2c91-6d43-4f08-b315-82c9e7a14630")
TOKEN_M5_SERVICIO=$(get_m2m_token "grupo-04" "c91a5d72-3e84-4b16-8f20-a6d9c713e542")
echo -n "  GET /api/v1/tarifas/reglas (scope tarifas:read): "
curl -s -o /dev/null -w "HTTP %{http_code}\n" "http://localhost:8087/api/v1/tarifas/reglas" \
  -H "Authorization: Bearer ${TOKEN_M9_M2M}"

echo ""
echo "=== 6. Importando tablero M9 en Grafana (http://localhost:3005) ==="
DASHBOARD_FILE="../2026-08-TPI/observability/m9-dashboard.json"
if [ -f "$DASHBOARD_FILE" ]; then
  for _ in 1 2 3 4 5; do
    if curl -s -o /dev/null "http://localhost:3005/api/health"; then break; fi
    sleep 2
  done
  DS_JSON=$(curl -s "http://admin:admin@localhost:3005/api/datasources" || echo "[]")
  PAYLOAD=$(node -e '
    const fs = require("fs");
    const raw = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    let dsList = [];
    try { dsList = JSON.parse(process.argv[2]); } catch {}
    const prom = Array.isArray(dsList) ? dsList.find(d => d.type === "prometheus") : null;
    const loki = Array.isArray(dsList) ? dsList.find(d => d.type === "loki") : null;
    if (raw.dashboard && Array.isArray(raw.dashboard.panels)) {
      for (const p of raw.dashboard.panels) {
        if (p.datasource && p.datasource.type === "prometheus" && prom && prom.uid) p.datasource.uid = prom.uid;
        if (p.datasource && p.datasource.type === "loki" && loki && loki.uid) p.datasource.uid = loki.uid;
      }
    }
    process.stdout.write(JSON.stringify(raw));
  ' "$DASHBOARD_FILE" "$DS_JSON" 2>/dev/null || cat "$DASHBOARD_FILE")
  GF_CODE=$(curl -s -o /dev/null -w "%{http_code}" -X POST "http://admin:admin@localhost:3005/api/dashboards/db" \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD" || true)
  echo "  Dashboard m9-reservas-observabilidad importado -> HTTP ${GF_CODE}"
else
  echo "  Aviso: no se encontró ${DASHBOARD_FILE}; omitiendo importación automática"
fi

echo ""
echo "=============================================================================="
echo "FRONTEND M9 CON LOGIN KEYCLOAK REAL (PKCE): http://localhost:5173/"
echo "FRONTEND M9 + SWAGGER (PUERTO M9):          http://localhost:8089/ y /docs"
echo "GRAFANA OBSERVABILIDAD (admin / admin):     http://localhost:3005/d/m9-reservas-observabilidad"
echo "KEYCLOAK M1 ADMIN (admin / admin):          http://localhost:8080/admin"
echo "BANDEJA DE EMAILS REALES DE M8 (Mailpit):   http://localhost:8025/"
echo "CONSOLA RABBITMQ (guest / guest):           http://localhost:15672/"
echo "=============================================================================="
echo "USUARIOS KEYCLOAK PRECARGADOS PARA PROBAR LOGIN EN http://localhost:5173/:"
echo "  - cliente1          / cliente1-contrasena-de-desarrollo          (ACTIVO en M2)"
echo "  - cliente2          / cliente2-contrasena-de-desarrollo          (ACTIVO en M2)"
echo "  - cliente3          / cliente3-contrasena-de-desarrollo          (BLOQUEADO en M2 -> 422)"
echo "  - operador1         / operador1-contrasena-de-desarrollo         (OPERADOR -> activar/despacho)"
echo "  - conductor1        / conductor1-contrasena-de-desarrollo        (CONDUCTOR)"
echo "  - cliente-operador1 / cliente-operador1-contrasena-de-desarrollo (CLIENTE + OPERADOR)"
echo "=============================================================================="
echo ""
echo "--- JWT cliente1 ACTIVO (sub=${CLIENTE1_ID}) ---"
echo "${TOKEN_CLIENTE1}"
echo ""
echo "--- JWT cliente2 ACTIVO (sub=${CLIENTE2_ID}) ---"
echo "${TOKEN_CLIENTE2}"
echo ""
echo "--- JWT cliente3 BLOQUEADO (sub=${CLIENTE3_ID}) ---"
echo "${TOKEN_CLIENTE3_BLOQUEADO}"
echo ""
echo "--- JWT operador1 (OPERADOR) ---"
echo "${TOKEN_OPERADOR1}"
echo ""
echo "--- JWT conductor1 (CONDUCTOR) ---"
echo "${TOKEN_CONDUCTOR1}"
echo ""
echo "--- JWT SERVICIO M5 (grupo-04: solicitud-be, SERVICIO -> webhook POST /despacho) ---"
echo "${TOKEN_M5_SERVICIO}"
echo ""
echo "--- JWT SERVICIO M9 (grupo-08: reservas-be, SERVICIO) ---"
echo "${TOKEN_M9_M2M}"
echo ""
