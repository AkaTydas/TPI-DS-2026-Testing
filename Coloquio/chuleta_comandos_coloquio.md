# Chuleta de Comandos para el Coloquio — Módulo 9 (Grupo 8)

> **Contexto importante del día D:**
> - **Exponemos 3.º** (dos profes a la vez), así que arrancamos casi ni bien empieza la clase. Todo tiene que estar levantado **15 minutos antes** mientras pasan los Grupos 1 y 2.
> - **Nota sobre el Frontend:** Esta chuleta cubre **terminal, Docker, `curl`, Postgres, Redis, RabbitMQ y tests**. Para operar paso a paso la interfaz web final (`Vista Cliente` + `Consola QA`), abrí directamente [guia_clics_frontend.md](./guia_clics_frontend.md). Si preferís consola o te piden probar en crudo, tenés la **Sección 4 en `curl`** lista para copiar y pegar.

---

## 1. Checklist Pre-Vuelo (15 minutos antes de pasar)

Ejecutar desde `/home/ArchTydas/UTN/3ro/Desarrollo/TPIposta/2026-08-TPI`:

1. **Verificar qué contenedores o puertos están corriendo** (`8089`, `5432`, `6379`, `5672`, `15672`, `8080`).
2. **Levantar el entorno elegido** (Docker standalone, dev local con `jwks-mock`, o integrado con M2/M7 reales).
3. **Confirmar `/health` verde:**
   ```bash
   curl -s http://localhost:8089/health | jq .
   ```
   *(Sin `jq`: `curl -s http://localhost:8089/health` — debe mostrar Postgres, Redis y RabbitMQ activos).*
4. **Dejar 4 pestañas abiertas en el navegador:**
   - `http://localhost:8089/` — Frontend M9 (`Vista Cliente` / `Consola QA`)
   - `http://localhost:8089/docs` — Swagger UI (`openapi.yaml`)
   - `http://localhost:8089/health` y `http://localhost:8089/config`
   - `http://localhost:15672/` — RabbitMQ Management (`guest` / `guest`)
   - `http://localhost:3005/d/m9-reservas-observabilidad` — Grafana LGTM (`admin` / `admin`, dashboard M9 + Tempo + Loki + Prometheus con los 6 módulos)
   - `https://two026-08-tpi-m9-reservas.onrender.com/` — Despliegue Cloud HTTPS en vivo (Render + Neon PostgreSQL TLS)
5. **Dejar abierta una pestaña extra con [mapa_arquitectura_final.html](./mapa_arquitectura_final.html)** y **VS Code** con `2026-08-TPI` abierto y buscador rápido (`Ctrl+P`) a mano.

---

## 2. Comandos Docker Compose

Todos los comandos se corren dentro de `2026-08-TPI/`.

### Opción A — Stack Estándar M9 (`docker-compose.yml`)
Levanta los contenedores nombrados: `m9-postgres` (`:5432`), `m9-redis` (`:6379`), `m9-rabbitmq` (`:5672` / UI `:15672`) y `m9-backend` (`:8089`).

```bash
# Levantar todo en segundo plano reconstruyendo la imagen de M9
docker compose up -d --build

# Ver estado y healthchecks de los 4 servicios
docker compose ps

# Ver logs en vivo solo del backend M9 (Ctrl+C para salir sin apagar nada)
docker compose logs -f m9-reservas

# Ver últimas 100 líneas de logs de todos los servicios
docker compose logs --tail=100

# Reconstruir y reiniciar SOLO m9-reservas sin reiniciar Postgres/Redis/RabbitMQ
docker compose up -d --build --no-deps m9-reservas

# Apagar contenedores conservando los datos de PostgreSQL (volumen pgdata)
docker compose down

# PELIGRO — Apagar y BORRAR volumen pgdata (reinicia la BD limpia con 01_init_schema.sql)
docker compose down -v
```

### Opción B — Híbrido Rápido para Coloquio (Infra en Docker + Backend Node + JWKS Mock en local)
Ideal si querés ver logs instantáneos en consola o editar/debuggear sin esperar `docker build`, y además emitir tokens RS256 reales al vuelo sin depender de un Keycloak externo:

```bash
# Terminal 1: levantar solo Postgres, Redis y RabbitMQ en Docker
docker compose up -d db redis rabbitmq

# Terminal 2: levantar mock JWKS + generador de tokens RS256 en puerto 8080
PORT=8080 node k6/jwks-mock.js

# Terminal 3: correr M9 en modo desarrollo con ts-node (con mocks de M2/M4/M5/M7 o URLs reales)
USE_EXTERNAL_MOCKS=true \
KEYCLOAK_ISSUER=http://localhost:8080/realms/ds-2026-realm \
KEYCLOAK_JWKS_URI=http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/certs \
KEYCLOAK_TOKEN_URI=http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/token \
KEYCLOAK_PUBLIC_URL=http://localhost:8080 \
npm run dev
```

### Opción C — Stack Integrado Consorcio (`docker-compose.integrado.yml`)
Levanta Grafana LGTM (`:3005`), Postgres, Redis, RabbitMQ, `jwks-mock` (`:8080`), **M2 real + MongoDB** (`:8082`), **M7 real + MySQL** (`:8087`), `openapi-mocks` (`:8090` proxy/mocks M4/M5/M8) y `m9-reservas` (`:8089`):

```bash
# Levantar entorno integrado completo
docker compose -f docker-compose.integrado.yml up -d

# Ver estado de todos los contenedores integrados
docker compose -f docker-compose.integrado.yml ps

# Seguir logs de M9, M2 o M7 en vivo
docker compose -f docker-compose.integrado.yml logs -f m9-reservas m2-clientes m7-tarifas

# Apagar todo el entorno integrado (agregá -v para limpiar bases)
docker compose -f docker-compose.integrado.yml down
```

### Opción D — Stacks auxiliares (`otel` / `k6`)
```bash
# Stack liviano de observabilidad OpenTelemetry + Grafana (:3005)
docker compose -f docker-compose.otel.yml up -d
docker compose -f docker-compose.otel.yml down

# Stack de carga k6
docker compose -f docker-compose.k6.yml up -d
docker compose -f docker-compose.k6.yml --profile run run --rm k6
```

### Opción E — Integración Real Completa de 7 Módulos (`Pruebas/`)
Para ensayar o demostrar **M9 contra las implementaciones reales de M1 Keycloak + M2 + M4 + M5 + M7 + M8** en local, usá la carpeta [`Pruebas/`](../Pruebas/README.md) (no corre dentro de `2026-08-TPI/`, sino en tu carpeta `Pruebas-Integracion/`):

```bash
cd /ruta/a/Pruebas-Integracion
docker compose -f docker-compose.pruebas.yml up --build -d
./seed-integracion.sh
```
- **Frontend M9 con Login Keycloak M1 real (PKCE `m9-front`):** `http://localhost:5173/` (`cliente1`, `cliente3` bloqueado, `operador1`, `conductor1`)
- **Grafana LGTM (Métricas OTel, Trazas Tempo y Logs Loki de los 6 módulos):** `http://localhost:3005/d/m9-reservas-observabilidad` (`admin` / `admin`)
- **API / Swagger M9:** `http://localhost:8089/` y `http://localhost:8089/docs`
- **Bandeja real de correos M8 (Mailpit):** `http://localhost:8025/` · **RabbitMQ:** `http://localhost:15672/` · **Keycloak Admin:** `http://localhost:8080/admin`
- **Apagar y limpiar volúmenes al terminar:** `docker compose -f docker-compose.pruebas.yml down -v`
- Ver el paso a paso completo de clonado, credenciales y pruebas en **[`Pruebas/README.md`](../Pruebas/README.md)**.

---

## 3. Comandos NPM, Build y Testing (`package.json`)

```bash
# Compilar TypeScript (src/ -> dist/) — 0 errores esperados
npm run build

# Ejecutar build compilado (producción)
npm start

# Ejecutar en desarrollo con ts-node
npm run dev

# Verificar sintaxis JS del frontend sin abrir navegador
node --check public/app.js

# Correr TODA la suite Jest (unitarios + integración: 16 suites / 128 tests)
npm test

# Correr con reporte de cobertura
npm run test:coverage

# Correr UN archivo de test específico (útil si el profe pregunta por un componente)
npx jest tests/integration/concurrencyAndSecurity.test.ts
npx jest tests/unit/m7Client.test.ts
npx jest tests/integration/health.test.ts

# Correr suite E2E real con Playwright en Chromium (5 tests E2E-1 a E2E-5)
npm run test:e2e

# Correr Playwright VIENDO el navegador Chromium haciendo los clics en vivo
npx playwright test --headed
```

---

## 4. Secuencia Completa en `curl` (Plan B / Demo desde Terminal)

> **Cuándo usar esto:** Si la UI se traba, si Teo todavía está retocando algo o si un profe te dice *"mostramelo directo contra la API por consola"*. Copiás bloque por bloque en la terminal.

### Bloque 0 — Variables base y generación de JWT RS256 válidos
*(Asume `M9` en `:8089` y `k6/jwks-mock.js` en `:8080`. Si usás Keycloak real, pegá los tokens en las variables `TOK_*` o usá el segundo bloque para `client_credentials`).*

```bash
export API="http://localhost:8089"
export CLIENTE_ID="11111111-1111-4111-8111-111111111111"
export IDEMP_KEY="$(cat /proc/sys/kernel/random/uuid)"
export FECHA_VIAJE="$(date -u -d '+90 minutes' '+%Y-%m-%dT%H:%M:%SZ')"
export FECHA_NUEVA="$(date -u -d '+150 minutes' '+%Y-%m-%dT%H:%M:%SZ')"

# Obtener tokens RS256 del jwks-mock.js para cada rol
export TOK_CLIENTE="$(curl -s "http://localhost:8080/token?sub=${CLIENTE_ID}&roles=CLIENTE" | node -e "const d=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(d.token)")"
export TOK_OTRO_CLIENTE="$(curl -s "http://localhost:8080/token?sub=22222222-2222-4222-8222-222222222222&roles=CLIENTE" | node -e "const d=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(d.token)")"
export TOK_CONDUCTOR="$(curl -s "http://localhost:8080/token?sub=conductor-01&roles=CONDUCTOR" | node -e "const d=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(d.token)")"
export TOK_OPERADOR="$(curl -s "http://localhost:8080/token?sub=operador-01&roles=OPERADOR" | node -e "const d=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(d.token)")"
export TOK_SERVICIO="$(curl -s "http://localhost:8080/token?sub=service-m5&roles=SERVICIO,solicitud-be" | node -e "const d=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(d.token)")"

echo "FECHA_VIAJE=$FECHA_VIAJE | IDEMP_KEY=$IDEMP_KEY"
```

*Alternativa si usás Keycloak real M2M (`client_credentials`):*
```bash
curl -s -X POST "http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=client_credentials" \
  -d "client_id=grupo-08" \
  -d "client_secret=${KEYCLOAK_CLIENT_SECRET}"
```

### Bloque 1 — Salud y Configuración Pública (`Avril` / `Gabi`) y Deploy Cloud (`Gus`)
```bash
# Salud profunda local (PG + Redis + reconexión RabbitMQ)
curl -i -s "$API/health"

# Config pública para PKCE del frontend
curl -s "$API/config"

# Verificación Cloud HTTPS en vivo (Render + Neon PostgreSQL TLS, RNF-12 / RNF-18)
export CLOUD_API="https://two026-08-tpi-m9-reservas.onrender.com"
curl -si "$CLOUD_API/health"                              # HTTP/2 200, database: "connected" + Strict-Transport-Security (HSTS)
curl -s -o /dev/null -w "Swagger: HTTP %{http_code}\n" -L "$CLOUD_API/docs"
curl -s -o /dev/null -w "Sin token: HTTP %{http_code}\n" "$CLOUD_API/reservas"   # HTTP 401 estricta (JWKS RS256)
```

### Bloque 2 — Crear Reserva + Idempotencia `201` / `200` / `409` (`Pablo`)
```bash
# 1) Crear reserva (devuelve 201 + header Location + reserva.id)
RESP_CREAR=$(curl -i -s -X POST "$API/reservas" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -H "X-Request-Id: demo-crear-001" \
  -d "{
    \"claveIdempotencia\": \"$IDEMP_KEY\",
    \"clienteId\": \"$CLIENTE_ID\",
    \"origen\": { \"direccion\": \"French 414, Resistencia\", \"latitud\": -27.4514, \"longitud\": -58.9867, \"alias\": \"UTN FRRe\" },
    \"destino\": { \"direccion\": \"Terminal de Omnibus, Resistencia\", \"latitud\": -27.4606, \"longitud\": -58.9839, \"alias\": \"Terminal\" },
    \"tipoVehiculo\": \"AUTO\",
    \"fechaHora\": \"$FECHA_VIAJE\",
    \"zonaHoraria\": \"America/Argentina/Buenos_Aires\"
  }")
echo "$RESP_CREAR"

# Extraer automáticamente el ID de la reserva recién creada
export RESERVA_ID="$(echo "$RESP_CREAR" | tr -d '\r' | awk -F'/reservas/' '/^[Ll]ocation:/ {print $2}')"
echo "RESERVA_ID=$RESERVA_ID"

# 2) Reenvío idéntico con misma claveIdempotencia -> devuelve 200 OK y mismo ID
curl -i -s -X POST "$API/reservas" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d "{
    \"claveIdempotencia\": \"$IDEMP_KEY\",
    \"clienteId\": \"$CLIENTE_ID\",
    \"origen\": { \"direccion\": \"French 414, Resistencia\", \"latitud\": -27.4514, \"longitud\": -58.9867, \"alias\": \"UTN FRRe\" },
    \"destino\": { \"direccion\": \"Terminal de Omnibus, Resistencia\", \"latitud\": -27.4606, \"longitud\": -58.9839, \"alias\": \"Terminal\" },
    \"tipoVehiculo\": \"AUTO\",
    \"fechaHora\": \"$FECHA_VIAJE\",
    \"zonaHoraria\": \"America/Argentina/Buenos_Aires\"
  }"

# 3) Misma claveIdempotencia con DISTINTO destino -> 409 Conflict
curl -i -s -X POST "$API/reservas" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d "{
    \"claveIdempotencia\": \"$IDEMP_KEY\",
    \"clienteId\": \"$CLIENTE_ID\",
    \"origen\": { \"direccion\": \"French 414, Resistencia\", \"latitud\": -27.4514, \"longitud\": -58.9867 },
    \"destino\": { \"direccion\": \"Sarmiento 500, Resistencia\", \"latitud\": -27.4450, \"longitud\": -58.9800 },
    \"tipoVehiculo\": \"MOTO\",
    \"fechaHora\": \"$FECHA_VIAJE\",
    \"zonaHoraria\": \"America/Argentina/Buenos_Aires\"
  }"
```

### Bloque 3 — Listado Paginado `DS-04` (`Avril`)
```bash
# Muestra headers X-Total-Count, X-Page, X-Page-Size, X-Total-Pages y X-Request-Id
curl -i -s "$API/reservas?clienteId=$CLIENTE_ID&page=1&size=5" \
  -H "Authorization: Bearer $TOK_CLIENTE"
```

### Bloque 4 — Consulta por ID, Caché Redis y Anti-IDOR (`Gianna / Kiara`)
```bash
# 1) CLIENTE dueño -> 200 OK (1.ª pega PG y carga Redis TTL 60s; 2.ª sale de Redis)
curl -i -s "$API/reservas/$RESERVA_ID" -H "Authorization: Bearer $TOK_CLIENTE"

# 2) Otro CLIENTE distinto -> 403 Forbidden (Anti-IDOR por sub)
curl -i -s "$API/reservas/$RESERVA_ID" -H "Authorization: Bearer $TOK_OTRO_CLIENTE"

# 3) CONDUCTOR antes de activar en M5 -> 403 Forbidden
curl -i -s "$API/reservas/$RESERVA_ID" -H "Authorization: Bearer $TOK_CONDUCTOR"
```

### Bloque 5 — Reprogramar `PATCH /reservas/:id` (`Mili`)
```bash
# 1) Body vacío -> 400 (Zod ModificarReservaSchema lo frena)
curl -i -s -X PATCH "$API/reservas/$RESERVA_ID" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d '{}'

# 2) Reprogramación válida (cambia vehículo y fecha) -> 200 OK
curl -i -s -X PATCH "$API/reservas/$RESERVA_ID" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d "{
    \"tipoVehiculo\": \"MOTO\",
    \"fechaHora\": \"$FECHA_NUEVA\"
  }"
```

### Bloque 6 — Activación en M5 + Cierre Anti-IDOR `403 -> 200` (`Gus`)
```bash
# 1) Intentar activar con token CLIENTE -> 403 Forbidden (RBAC mínimo privilegio)
curl -i -s -X POST "$API/reservas/$RESERVA_ID/activar" \
  -H "Authorization: Bearer $TOK_CLIENTE"

# 2) Activar con token OPERADOR -> 200 OK y capturar solicitudDespachoId real
RESP_ACT=$(curl -s -X POST "$API/reservas/$RESERVA_ID/activar" \
  -H "Authorization: Bearer $TOK_OPERADOR")
echo "$RESP_ACT"
export SOLICITUD_ID="$(echo "$RESP_ACT" | node -e "const d=JSON.parse(require('fs').readFileSync(0,'utf8'));process.stdout.write(d.solicitudDespachoId || '')")"
echo "SOLICITUD_ID=$SOLICITUD_ID"

# 3) Repetir GET con CONDUCTOR -> ahora SÍ devuelve 200 OK
curl -i -s "$API/reservas/$RESERVA_ID" -H "Authorization: Bearer $TOK_CONDUCTOR"
```

### Bloque 7 — Webhook M5 e Historial Inmutable (`Sol`)
```bash
# 1) Probar 409 CONFLICTO si M5 manda un solicitud_id distinto al asignado
curl -i -s -X POST "$API/reservas/$RESERVA_ID/despacho" \
  -H "Authorization: Bearer $TOK_SERVICIO" \
  -H "Content-Type: application/json" \
  -d "{\"solicitud_id\":\"sol-erronea-999\",\"resultado\":\"CONFIRMADA\",\"fecha\":\"$(date -u '+%Y-%m-%dT%H:%M:%SZ')\"}"

# 2) Callback webhook válido desde M5 (requiere SERVICIO / solicitud-be / reservas-be) -> ACTIVADA
curl -i -s -X POST "$API/reservas/$RESERVA_ID/despacho" \
  -H "Authorization: Bearer $TOK_SERVICIO" \
  -H "Content-Type: application/json" \
  -d "{\"solicitud_id\":\"$SOLICITUD_ID\",\"resultado\":\"CONFIRMADA\",\"fecha\":\"$(date -u '+%Y-%m-%dT%H:%M:%SZ')\"}"

# 3) Consultar historial completo auditable (RF-9.12)
curl -i -s "$API/reservas/$RESERVA_ID/historial" \
  -H "Authorization: Bearer $TOK_CLIENTE"
```

### Bloque 8 — Cancelación sobre una segunda reserva (`Teo`)
```bash
export IDEMP_CANCEL="$(cat /proc/sys/kernel/random/uuid)"
RESP_2=$(curl -i -s -X POST "$API/reservas" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d "{
    \"claveIdempotencia\": \"$IDEMP_CANCEL\",
    \"clienteId\": \"$CLIENTE_ID\",
    \"origen\": { \"direccion\": \"French 414, Resistencia\", \"latitud\": -27.4514, \"longitud\": -58.9867 },
    \"destino\": { \"direccion\": \"Aeropuerto Resistencia\", \"latitud\": -27.4500, \"longitud\": -59.0561 },
    \"tipoVehiculo\": \"AUTO\",
    \"fechaHora\": \"$FECHA_VIAJE\",
    \"zonaHoraria\": \"America/Argentina/Buenos_Aires\"
  }")
export RESERVA_2_ID="$(echo "$RESP_2" | tr -d '\r' | awk -F'/reservas/' '/^[Ll]ocation:/ {print $2}')"

# 1) Motivo demasiado corto -> 400 (mínimo 3 chars)
curl -i -s -X POST "$API/reservas/$RESERVA_2_ID/cancelar" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d '{"motivo":"no"}'

# 2) Cancelación válida -> 200 OK (CANCELADA + registro en historial + evaluación cargo M7)
curl -i -s -X POST "$API/reservas/$RESERVA_2_ID/cancelar" \
  -H "Authorization: Bearer $TOK_CLIENTE" \
  -H "Content-Type: application/json" \
  -d '{"motivo":"Cambio de horario de vuelo en demostración"}'
```

---

## 5. Inspección Directa de Infraestructura en Vivo (si el profe pide evidencia)

### PostgreSQL (`m9-postgres`)
```bash
# Abrir consola psql dentro del contenedor
docker exec -it m9-postgres psql -U postgres -d m9_reservas
```
Consultas rápidas en un solo comando (sin entrar al shell interactivo):
```bash
# Ver las 3 tablas creadas
docker exec m9-postgres psql -U postgres -d m9_reservas -c "\dt"

# Ver las últimas 5 reservas
docker exec m9-postgres psql -U postgres -d m9_reservas -c \
  "SELECT id, cliente_id, estado, tipo_vehiculo, tarifa_estimada, solicitud_despacho_id FROM reservas ORDER BY creado_en DESC LIMIT 5;"

# Ver el historial inmutable (RF-9.12) de las últimas 10 transiciones
docker exec m9-postgres psql -U postgres -d m9_reservas -c \
  "SELECT reserva_id, tipo_evento, actor_rol, motivo, fecha_hora FROM historial_reservas ORDER BY fecha_hora DESC LIMIT 10;"

# Ver claves guardadas en registro_idempotencia
docker exec m9-postgres psql -U postgres -d m9_reservas -c \
  "SELECT clave_idempotencia, codigo_estado, creado_en FROM registro_idempotencia ORDER BY creado_en DESC LIMIT 5;"
```

### Redis (`m9-redis`)
```bash
# Probar PING
docker exec m9-redis redis-cli PING

# Listar todas las claves cacheadas actualmente (tarifas M7, reservas, locks activos)
docker exec m9-redis redis-cli KEYS '*'

# Ver cuánto TTL (segundos de vida) le queda a una clave puntual
docker exec m9-redis redis-cli TTL "CLAVE_QUE_SALIO_EN_KEYS"

# Escuchar comandos en TIEMPO REAL mientras hacés GET / POST / PATCH desde la UI (Ctrl+C para cortar)
docker exec -it m9-redis redis-cli MONITOR
```

### RabbitMQ (`m9-rabbitmq`)
- **UI visual:** `http://localhost:15672` (usuario **`guest`**, contraseña **`guest`**) → pestaña **Exchanges** → clic en **`movilidad.eventos`**.
- **Por consola:**
```bash
# Listar exchanges activos (debe figurar movilidad.eventos tipo topic)
docker exec m9-rabbitmq rabbitmqctl list_exchanges

# Listar colas y cantidad de mensajes listos / sin consumir
docker exec m9-rabbitmq rabbitmqctl list_queues name messages consumers
```

---

## 6. Troubleshooting de Emergencia (los 7 salvavidas del día D)

| Problema en vivo | Causa probable | Solución en 10 segundos |
| :--- | :--- | :--- |
| **`bind: address already in use` (`8089`, `5432`, `6379`, `8080`)** | Quedó un contenedor viejo o proceso local de Node corriendo | Ver qué usa el puerto: `ss -tulpn \| grep 8089` o `docker ps`; parar el viejo con `docker stop <id>` o `docker compose down`. |
| **`relation "reservas" does not exist` en Postgres** | El volumen `pgdata` existía vacío o no corrió `sql/01_init_schema.sql` | Correr: `docker exec -i m9-postgres psql -U postgres -d m9_reservas < sql/01_init_schema.sql` (es idempotente `IF NOT EXISTS`). |
| **`GET /health` muestra RabbitMQ caído** | RabbitMQ tardó más en arrancar que Node | Volver a pegar a `GET /health` después de 3 segundos: `healthCheck` dispara `rabbitClient.ensureConnected()` automáticamente y lo reconecta sin reiniciar Node. |
| **Falla `POST /reservas` con `503 Service Unavailable`** | Un módulo externo real (M2/M4/M7) está apagado o con Circuit Breaker abierto | Si es demo standalone de M9, levantar con `USE_EXTERNAL_MOCKS=true` (en `.env` o compose) y reiniciar `m9-reservas`. |
| **`401 Unauthorized` al pegar un JWT** | El token expiró, o el `iss` / `jwksUri` no coincide con quien firmó | Pedir token fresco a `http://localhost:8080/token?...` o verificar en `/config` que `KEYCLOAK_ISSUER` coincida exacto con el claim `iss` del JWT. |
| **`403 Forbidden` inesperado en demo** | Usaste JWT de `CLIENTE` para activar/webhook, o `CONDUCTOR` antes de activar | Revisar `reservationRoutes.ts`: activar requiere `OPERADOR`/`SERVICIO`; webhook requiere `SERVICIO`/`solicitud-be`; `CONDUCTOR` requiere viaje ya activado. |
| **El navegador muestra JS/UI vieja después de editar `public/`** | Caché del navegador | Hacer recarga forzada **`Ctrl + Shift + R`** (o abrir ventana incógnito). |
