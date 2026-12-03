# Guion Completo de Pruebas en Vivo — Todos los Integrantes (Turnos 1 al 10)

> **Para qué sirve este archivo:** Es una **única hoja de ruta autocontenida** para ir probando por Discord, paso a paso y sin saltar entre otros documentos, **todos los escenarios reales** de cada uno de los **10 integrantes** sobre el stack completo de **7 módulos reales (`M1 Keycloak + M2 + M4 + M5 + M7 + M8 + M9`)**.

---

## 0. Preparación Rápida (antes de arrancar la ronda)

### A. Levantar los 7 módulos y cargar datos iniciales
Desde tu carpeta de trabajo `Pruebas-Integracion/`:

```bash
docker compose -f docker-compose.pruebas.yml up --build -d
# Esperar ~20-30s a que inicien Keycloak, MySQL y Postgres
./seed-integracion.sh
```

> `./seed-integracion.sh` verifica los **7 módulos en `HTTP 200`**, extiende el vencimiento de los tokens locales de Keycloak a **2 horas (`7200s`)**, crea clientes activos/bloqueados en M2, carga los emails en M8 y te imprime los **7 JWT RS256 reales** listos para copiar si hace falta.

### B. Dejar abiertas 5 pestañas en el navegador
1. **Frontend M9 con Login PKCE real M1:** `http://localhost:5173/`
2. **Swagger UI M9 (API OpenAPI `0.2.0`):** `http://localhost:8089/docs`
3. **Grafana Observabilidad (Métricas + Tempo + Loki):** `http://localhost:3005/d/m9-reservas-observabilidad` *(usuario `admin` / clave `admin`)*
4. **Mailpit (Bandeja real de correos M8):** `http://localhost:8025/`
5. **RabbitMQ Management:** `http://localhost:15672/` *(usuario `guest` / clave `guest`)*

### C. Usuarios precargados en Keycloak M1 (`ds-2026-realm`)

| Actor | Login en `:5173/` (botón **Iniciar sesión con Keycloak (M1)**) | UUID (`sub`) | Para qué turno se usa |
| :--- | :--- | :--- | :--- |
| **Cliente Activo 1** | `cliente1` / `cliente1-contrasena-de-desarrollo` | `c1e00000-0000-4000-8000-000000000001` | Turnos 1, 2, 3, 4, 5, 6, 7, 10 |
| **Cliente Activo 2** | `cliente2` / `cliente2-contrasena-de-desarrollo` | `c1e00000-0000-4000-8000-000000000002` | Turno 4 (Anti-IDOR entre clientes) |
| **Cliente Bloqueado M2** | `cliente3` / `cliente3-contrasena-de-desarrollo` | `c1e00000-0000-4000-8000-000000000003` | Turno 1 (`422` por bloqueo en M2) |
| **Cliente sin perfil M2** | `cliente-operador1` / `cliente-operador1-contrasena-de-desarrollo` | `d0b00000-0000-4000-8000-000000000001` | Turno 3 (`422 CLIENTE_INEXISTENTE`) |
| **Operador** | `operador1` / `operador1-contrasena-de-desarrollo` | `0be00000-0000-4000-8000-000000000001` | Turno 2 (`403`), Turno 8 (`POST /activar`) |
| **Conductor** | `conductor1` / `conductor1-contrasena-de-desarrollo` | `c0d00000-0000-4000-8000-000000000001` | Turno 4 (`403` pre-M5) → Turno 8 (`200` post-M5) |
| **M5 Servicio (M2M)** | Pegar **`JWT SERVICIO M5`** (`grupo-04`) de `./seed-integracion.sh` | *(service-account)* | Turno 9 (`POST /reservas/:id/despacho`) |

### D. Truco de reservas para no pisarse entre turnos
Vamos a manejar **4 reservas** con objetivos distintos:
- **Reserva A (Principal):** `+2 hs`, `AUTO` → pasa por **Pablo (1)** → **Gianna (4)** → **Mili (6: PATCH)** → **Gus (8: Activar M5)** → **Sol (9: Webhook `ACTIVADA` + Historial)**.
- **Reserva B (Tardía):** `+40 min`, `AUTO` → para **Teo (7: Cancelación tardía con cargo real `800 ARS` en M7)**.
- **Reserva C (Concurrencia / Sin cargo):** `+2 hs` → para probar cancelación sin cargo y **`2x Cancelar en paralelo`** (7).
- **Reserva D (Vencimiento / Scheduler):** creada aparte en el **Turno 10** para **Agustín** (recordatorio, auto-activación y vencimiento).

> **Tip importante de UI en `Consola QA`:**
> 1. El campo **`clienteId`** viene precargado con `11111111-...`: cuando uses `cliente1` cambialo por **`c1e00000-0000-4000-8000-000000000001`** (y si sos `operador1` dejalo **vacío** para listar todas).
> 2. La lista de reservas del bloque **2. Consultar, Paginar (DS-04) y Redis** está **scrolleando abajo a la izquierda**. Hacé clic sobre una reserva de esa lista para seleccionarla antes de usar el bloque **3** (derecha).

---

## Turno 1 — Pablo (`POST /reservas`, Validaciones, Idempotencia `201`/`200`/`409` y M2/M4/M7)

> Logueate en `http://localhost:5173/` → **`Conectar sesión`** → **`Iniciar sesión con Keycloak (M1)`** con **`cliente1`** / `cliente1-contrasena-de-desarrollo`.

- [ ] **1.1 Crear Reserva A (vía `Vista Cliente`):**
  - Origen: chip **`UTN FRRe`** · Destino: chip **`Terminal`** · Vehículo: **`Auto`** · Horario: **`En 2 horas`**.
  - Clic en **`Confirmar reserva`**.
  - **Esperado:** Banner verde **`201 Created`**, estado **`CONFIRMADA`**, `tarifaEstimada: 1000` (calculada por M7 real) y aparece en **Mis viajes**. **Guardate este `ID_A`.**
- [ ] **1.2 Geocodificación por texto en M4 (`UbicacionEntrada` string):**
  - Abrí una terminal y ejecutá (usando el token `cliente1` de `./seed-integracion.sh`):
    ```bash
    TOKEN_C1="<PEGAR_JWT_CLIENTE1>"
    FECHA_2H=$(date -u -d "+120 minutes" +%Y-%m-%dT%H:%M:%SZ)
    curl -s -w "\nHTTP %{http_code}\n" -X POST http://localhost:8089/reservas \
      -H "Authorization: Bearer $TOKEN_C1" -H "Content-Type: application/json" \
      -d "{\"clienteId\":\"c1e00000-0000-4000-8000-000000000001\",\"claveIdempotencia\":\"geo-$(date +%s)\",\"origen\":\"Plaza 25 de Mayo, Resistencia\",\"destino\":\"Campus UTN, Resistencia\",\"fechaHora\":\"$FECHA_2H\",\"zonaHoraria\":\"America/Argentina/Buenos_Aires\",\"tipoVehiculo\":\"AUTO\"}"
    ```
  - **Esperado:** **`HTTP 201`**, M4 devolvió las coordenadas reales de ambas direcciones (`latitud` / `longitud` completas).
- [ ] **1.3 Idempotencia (`200 OK` vs `409 Conflict`):**
  - Pasá a **`Consola QA`**, bloque **1. Crear Reserva**.
  - Cambiá `clienteId` a `c1e00000-0000-4000-8000-000000000001`.
  - Tocá **`Nuevo UUID`** → **`+2 hs (normal)`** → **`POST /reservas`** → **`201 Created`**.
  - Tocá **`Reusar última clave`** → **`POST /reservas`** sin cambiar nada → **Esperado:** **`HTTP 200`** con **exactamente el mismo `id`** de reserva.
  - Ahora cambiá `tipoVehiculo` a **`MOTO`** (o cambiá `Destino dirección`) manteniendo la misma `claveIdempotencia` → **`POST /reservas`** → **Esperado:** **`HTTP 409 CONFLICTO` / `CONFLICTO_IDEMPOTENCIA`**.
- [ ] **1.4 Validaciones de negocio negativas (`400` y `422`):**
  - En **`Consola QA`** bloque 1:
    - **`Origen=Destino (400)`** → `POST /reservas` → **`HTTP 400`** (`ORIGEN_DESTINO_IGUALES`).
    - **`Fuera cobertura (422)`** → `POST /reservas` → **`HTTP 422`** (M4 rechaza la zona fuera de Resistencia).
    - **`Reset coords`** → **`+15 min (422)`** → `POST /reservas` → **`HTTP 422`** (menor a 30 min de anticipación mínima).
    - **`-10 min (422)`** → `POST /reservas` → **`HTTP 422`** (fecha en el pasado).
- [ ] **1.5 Cliente bloqueado en M2 (`422`):**
  - Cambiá de sesión a **`cliente3`** (`cliente3-contrasena-de-desarrollo`) e intentá crear una reserva normal en **`Vista Cliente`**.
  - **Esperado:** M2-G1 responde `BLOQUEADO` y M9 rechaza con **`HTTP 422`** (*"El cliente ... se encuentra bloqueado"*). *(Volvé a loguearte como `cliente1` al terminar).*
- [ ] **1.6 Verificar persistencia en PostgreSQL (`m9-db`):**
  ```bash
  docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
    -c "SELECT id, estado, tarifa_estimada, moneda FROM reservas ORDER BY creado_en DESC LIMIT 5;"
  ```
  - **Esperado:** filas persistidas con su `tarifa_estimada` y registros en `registro_idempotencia`.

---

## Turno 2 — Gabi (Keycloak M1, JWKS `RS256`, PKCE `S256`, RBAC, M2M y HSTS)

- [ ] **2.1 Endpoint público `GET /config` (sin secretos):**
  - Abrí `http://localhost:5173/config` en una pestaña (o `curl -s http://localhost:5173/config | jq .`).
  - **Esperado:** devuelve `keycloakUrl`, `keycloakRealm: "ds-2026-realm"`, `keycloakFrontClientId: "m9-front"`, `anticipationMinMinutes: 30`, `freeCancellationMinutes: 60` y **cero secretos** (`clientSecret` nunca sale).
- [ ] **2.2 Login PKCE `S256` real contra Keycloak M1:**
  - En `http://localhost:5173/` → **`Conectar sesión`** → **`Iniciar sesión con Keycloak (M1)`** con `cliente1`.
  - **Esperado:** vuelve conectado (`SESIÓN INICIADA CON M1`) y el cuadro de sesión muestra `Usuario (sub)`, `Roles: CLIENTE` y expiración **+2 horas** (`7200s`).
- [ ] **2.3 Token ausente o inválido (`401`):**
  ```bash
  curl -s -w "\nSin token -> HTTP %{http_code}\n" http://localhost:8089/reservas
  curl -s -w "\nToken trucho -> HTTP %{http_code}\n" -H "Authorization: Bearer token.invalido.123" http://localhost:8089/reservas
  ```
  - **Esperado:** ambos devuelven **`HTTP 401`**.
- [ ] **2.4 RBAC de mínimo privilegio (`403` por rol insuficiente):**
  - Con sesión **`cliente1` (`CLIENTE`)**, en **`Consola QA`** → seleccioná **Reserva A** → pestaña **`Activar y Webhook M5`** → tocá **`POST /activar (M5 real)`**.
    - **Esperado:** **`HTTP 403`** (*solo `OPERADOR` o `SERVICIO`*).
  - Ahora con sesión **`operador1` (`OPERADOR`)**, tocá **`POST /despacho (solicitud-be / SERVICIO)`**.
    - **Esperado:** **`HTTP 403`** (*solo `SERVICIO`, `solicitud-be` o `reservas-be`*).
- [ ] **2.5 Seguridad HTTP y HSTS (`trust proxy`):**
  ```bash
  curl -sI -H "X-Forwarded-Proto: https" http://localhost:8089/health | grep -iE "strict-transport-security|x-frame-options|x-content-type-options"
  ```
  - **Esperado:** aparecen `Strict-Transport-Security: max-age=31536000; includeSubDomains`, `X-Frame-Options: DENY` y `X-Content-Type-Options: nosniff`.
- [ ] **2.6 Token M2M real (`grupo-08` → M7):**
  - Confirmar en logs que M9 pidió su propio token `client_credentials` (`AUTH_DISABLED=false` en M7):
    ```bash
    docker compose -f docker-compose.pruebas.yml logs --tail=20 m7-tarifas
    ```
  - **Esperado:** peticiones `POST /api/v1/tarifas/estimaciones` respondieron **`200`** autenticadas por Keycloak real.

---

## Turno 3 — Fabri (`HttpClient`, Circuit Breaker `opossum`, Caché Redis M7, M2 `422`)

- [ ] **3.1 Caché Redis de tarifas M7 (TTL 10 min = 600s):**
  - Con **`cliente1`**, en **`Consola QA`** creá 2 reservas distintas (`Nuevo UUID` en la 2da) con **exactamente el mismo trayecto, vehículo y franja horaria**:
  - Verificá la clave y su TTL en Redis:
    ```bash
    docker compose -f docker-compose.pruebas.yml exec -T redis redis-cli KEYS "cache:m7:tarifa:*"
    docker compose -f docker-compose.pruebas.yml exec -T redis redis-cli TTL "$(docker compose -f docker-compose.pruebas.yml exec -T redis redis-cli KEYS 'cache:m7:tarifa:*' | head -n 1 | tr -d '\r')"
    ```
  - **Esperado:** existe `cache:m7:tarifa:AUTO:...` con TTL cercano a `600` segundos y la 2da reserva responde en pocos ms sin golpear a `m7-tarifas`.
- [ ] **3.2 Cliente inexistente en M2 (`422 CLIENTE_INEXISTENTE`, sin abrir el Circuit Breaker):**
  - Pedí token de `cliente-operador1` (no tiene perfil en M2) y probá crear una reserva:
    ```bash
    T_SIN_PERFIL=$(curl -s -X POST "http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/token" -d "grant_type=password&client_id=m9-front&username=cliente-operador1&password=cliente-operador1-contrasena-de-desarrollo" | node -e "console.log(JSON.parse(require('fs').readFileSync(0,'utf8')).access_token)")
    F_2H=$(date -u -d "+120 minutes" +%Y-%m-%dT%H:%M:%SZ)
    curl -s -w "\nHTTP %{http_code}\n" -X POST http://localhost:8089/reservas -H "Authorization: Bearer $T_SIN_PERFIL" -H "Content-Type: application/json" \
      -d "{\"clienteId\":\"d0b00000-0000-4000-8000-000000000001\",\"claveIdempotencia\":\"sin-perfil-$(date +%s)\",\"origen\":{\"latitud\":-27.4514,\"longitud\":-58.9867,\"direccion\":\"A\"},\"destino\":{\"latitud\":-27.4606,\"longitud\":-58.9839,\"direccion\":\"B\"},\"fechaHora\":\"$F_2H\",\"zonaHoraria\":\"America/Argentina/Buenos_Aires\",\"tipoVehiculo\":\"AUTO\"}"
    ```
  - **Esperado:** **`HTTP 422`** (`errorFilter` de `HttpClient` ignora 4xx y NO abre el circuito).
- [ ] **3.3 Apertura real del Circuit Breaker (`opossum`) y recuperación (Half-Open → Closed):**
  ```bash
  # 1. Limpiar caché M7 de Redis y detener m7-tarifas
  docker compose -f docker-compose.pruebas.yml exec -T redis redis-cli FLUSHDB
  docker compose -f docker-compose.pruebas.yml stop m7-tarifas

  # 2. Disparar 6 requests nuevos hacia M7 caído (con cliente1)
  TOKEN_C1="<PEGAR_JWT_CLIENTE1>"
  F_2H=$(date -u -d "+120 minutes" +%Y-%m-%dT%H:%M:%SZ)
  for i in 1 2 3 4 5 6; do
    curl -s -o /dev/null -w "Intento $i -> HTTP %{http_code}\n" -X POST http://localhost:8089/reservas \
      -H "Authorization: Bearer $TOKEN_C1" -H "Content-Type: application/json" \
      -d "{\"clienteId\":\"c1e00000-0000-4000-8000-000000000001\",\"claveIdempotencia\":\"cb-$i-$(date +%s)\",\"origen\":{\"latitud\":-27.4514,\"longitud\":-58.9867,\"direccion\":\"A\"},\"destino\":{\"latitud\":-27.4606,\"longitud\":-58.9839,\"direccion\":\"B\"},\"fechaHora\":\"$F_2H\",\"zonaHoraria\":\"America/Argentina/Buenos_Aires\",\"tipoVehiculo\":\"AUTO\"}"
  done

  # 3. Ver apertura en logs de M9
  docker compose -f docker-compose.pruebas.yml logs --tail=20 m9-backend | grep -i "CircuitBreaker"

  # 4. Levantar M7 de nuevo, esperar resetTimeout (16s) y verificar recuperación
  docker compose -f docker-compose.pruebas.yml start m7-tarifas
  sleep 16
  curl -s -w "\nRecuperado -> HTTP %{http_code}\n" -X POST http://localhost:8089/reservas \
    -H "Authorization: Bearer $TOKEN_C1" -H "Content-Type: application/json" \
    -d "{\"clienteId\":\"c1e00000-0000-4000-8000-000000000001\",\"claveIdempotencia\":\"cb-ok-$(date +%s)\",\"origen\":{\"latitud\":-27.4514,\"longitud\":-58.9867,\"direccion\":\"A\"},\"destino\":{\"latitud\":-27.4606,\"longitud\":-58.9839,\"direccion\":\"B\"},\"fechaHora\":\"$F_2H\",\"zonaHoraria\":\"America/Argentina/Buenos_Aires\",\"tipoVehiculo\":\"AUTO\"}"
  docker compose -f docker-compose.pruebas.yml logs --tail=15 m9-backend | grep -i "CircuitBreaker"
  ```
  - **Esperado:** Los intentos caen en **`HTTP 503`** y aparece `[CircuitBreaker] Circuito ABIERTO`; tras levantar M7 y esperar 16s pasa por `SEMI-ABIERTO` → **`Circuito CERRADO`** y la reserva responde **`HTTP 201`**.

---

## Turno 4 — Gianna / Kiara (`GET /reservas/:id`, Caché Redis 60s y Anti-IDOR `403 → 200`)

- [ ] **4.1 Cache-Aside Redis (`GET /reservas/:id`, TTL 60s):**
  - Logueado como **`cliente1`**, en **`Consola QA`** → bloque **2**, pegá **`ID_A`** en **`Consultar por ID (UUID)`** y tocá **`GET /:id`**.
  - Chequeá Redis al instante:
    ```bash
    docker compose -f docker-compose.pruebas.yml exec -T redis redis-cli TTL "cache:reserva:<ID_A>"
    ```
  - Tocá **`GET /:id`** una segunda vez y compará los ms en **4. Inspector HTTP y Headers**.
  - **Esperado:** TTL entre `1` y `60` segundos, y el 2do `GET /:id` baja la latencia (HIT en Redis).
- [ ] **4.2 Anti-IDOR entre Clientes (`cliente2` → `403`):**
  - Logueate como **`cliente2`** (`cliente2-contrasena-de-desarrollo`).
  - Intentá consultar **`GET /:id`** de la **Reserva A** (que pertenece a `cliente1`).
  - **Esperado:** **`HTTP 403`** (*"No tiene permisos para ver esta reserva"*).
- [ ] **4.3 Anti-IDOR de `CONDUCTOR` antes de activación (`conductor1` → `403`):**
  - Logueate como **`conductor1`** (`conductor1-contrasena-de-desarrollo`).
  - Consultá **`GET /:id`** de la **Reserva A** (todavía en `CONFIRMADA` sin `solicitudDespachoId`).
  - **Esperado:** **`HTTP 403`**. *(Dejamos `ID_A` anotado: en el **Turno 8** de Gus, cuando se active en M5, volvemos a probar con `conductor1` y tiene que dar **`200 OK`**).*

---

## Turno 5 — Avril (`GET /reservas` paginado `DS-04`, `X-Request-Id`, `errorHandler`, Logs JSON y `/health`)

> Volvé a loguearte como **`cliente1`**.

- [ ] **5.1 Healthcheck completo (`GET /health`):**
  - Tocá **`GET /health`** arriba en **`Consola QA`** (o `curl -s http://localhost:8089/health | jq .`).
  - **Esperado:** **`HTTP 200`**, pills verdes **`PostgreSQL connected`**, **`Redis connected`**, **`RabbitMQ connected`**.
- [ ] **5.2 Listado paginado y headers `DS-04` (`GET /reservas`):**
  - En **`Consola QA`** bloque **2**: poné `clienteId = c1e00000-0000-4000-8000-000000000001`, `page = 1`, `size = 2` y tocá **`GET /reservas`**.
  - Mirá las cabeceras en **`4. Inspector HTTP y Headers`** (o con `curl -i`):
    - **`x-total-count`**, **`x-page`**, **`x-page-size`**, **`x-total-pages`**, **`x-request-id`**.
  - Tocá **`Siguiente`** y luego **`Anterior`**.
  - **Esperado:** cambia `page` y los registros paginados con `size=2`.
- [ ] **5.3 Trazabilidad `X-Request-Id` + Logs JSON estructurados (M9 y M7):**
  - Eco del header en HTTP (`GET /health` devuelve el header pero no loguea a consola para no llenar stdout con healthchecks):
    ```bash
    curl -si -H "X-Request-Id: trace-avril-coloquio-01" http://localhost:8089/health | grep -i x-request-id
    ```
  - Para verlo **logueado y propagado entre microservicios**, poné `trace-avril-coloquio-01` en **`X-Request-Id`** dentro del modal **`Conectar sesión`** (al crear/cancelar una reserva desde la UI) o tirá este `POST /reservas`:
    ```bash
    TOKEN_C1="<PEGAR_JWT_CLIENTE1>"
    F_2H=$(date -u -d "+120 minutes" +%Y-%m-%dT%H:%M:%SZ)
    curl -si -X POST http://localhost:8089/reservas \
      -H "Authorization: Bearer $TOKEN_C1" -H "Content-Type: application/json" \
      -H "X-Request-Id: trace-avril-coloquio-01" \
      -d "{\"clienteId\":\"c1e00000-0000-4000-8000-000000000001\",\"claveIdempotencia\":\"trace-$(date +%s)\",\"origen\":{\"latitud\":-27.4514,\"longitud\":-58.9867,\"direccion\":\"A\"},\"destino\":{\"latitud\":-27.4606,\"longitud\":-58.9839,\"direccion\":\"B\"},\"fechaHora\":\"$F_2H\",\"zonaHoraria\":\"America/Argentina/Buenos_Aires\",\"tipoVehiculo\":\"AUTO\"}" | grep -i x-request-id

    docker compose -f docker-compose.pruebas.yml logs --tail=30 m9-backend m7-tarifas | grep "trace-avril-coloquio-01"
    ```
  - **Esperado:** el header `x-request-id: trace-avril-coloquio-01` vuelve en la respuesta HTTP **y** aparece correlacionado tanto en el log JSON de **`m9-backend`** (`"requestId"`) como en el de **`m7-tarifas`** (`"request_id"`).
- [ ] **5.4 Formato de error uniforme (`{ codigo, mensaje, detalle }`):**
  - En **`Consultar por ID (UUID)`** pegá `00000000-0000-4000-8000-000000000099` y tocá **`GET /:id`** (o pasá un texto que no es UUID válido como `abc`).
  - **Esperado:** **`HTTP 404`** (o **`400`** si no es UUID) respetando `{ codigo, mensaje, detalle }`.
- [ ] **5.5 Ver métricas y trazas distribuidas de los 6 módulos en Grafana (`http://localhost:3005/`):**
  - Abrí **`http://localhost:3005/d/m9-reservas-observabilidad`** (`admin` / `admin`) → verificá en vivo los contadores de negocio (`reservas_creadas_total`, `reservas_activaciones_total`, `reservas_modificaciones_total`, `reservas_cancelaciones_total`), Throughput HTTP, Latencia p95 y Logs de Loki.
  - Para ver el salto completo entre microservicios en **Tempo**: menú izquierdo **`Explore`** → datasource **`Tempo`** → pestaña **`Search`** (o **`TraceQL`**) y filtrá por `{ span.http.request_id = "trace-avril-coloquio-01" }` (o por Service Name `m9-reservas-grupo-08` / `m5-despacho-grupo-04`).
  - **Esperado:** aparece la traza completa con spans de **`m9-reservas-grupo-08`**, **`m2-clientes-grupo-01`**, **`m4-ubicacion-grupo-14`**, **`m7-tarifas-grupo-06`**, **`m8-notificaciones-grupo-10`** y **`m5-despacho-grupo-04`**.

---

## Turno 6 — Mili (`PATCH /reservas/:id`, Revalidación M7, Invalidación Redis y Auditoría)

> Con sesión **`cliente1`**.

- [ ] **6.1 Reprogramación exitosa de Reserva A (`Vista Cliente`):**
  - En **`Vista Cliente`** → **Mis viajes**, tocá **`Actualizar`** → ubicá **Reserva A** → clic en **`Reprogramar`**.
  - Cambiá **`Tipo de vehículo`** de `Auto` a **`Moto`** y adelantá/retrasá **`Nueva fecha y hora`** unos `+30 min` → clic en **`Guardar cambios`**.
  - **Esperado:** Banner verde **`HTTP 200`**, la tarjeta pasa a **`Moto`** y la tarifa estimada se recalcula automáticamente contra M7 real (**`1000 ARS` → `600 ARS`**).
- [ ] **6.2 Invalidación de caché Redis + Correo en Mailpit:**
  - En **`Consola QA`** hacé **`GET /:id`** sobre **`ID_A`** → devuelve los datos ya actualizados (`MOTO`, `600 ARS`, sin datos viejos en caché).
  - En **Mailpit (`http://localhost:8025/`)** → aparece el email real **`Reserva modificada` / `Reserva de viaje modificada`** para `cliente1@ejemplo.test`.
- [ ] **6.3 Validación negativa de `PATCH` vacío (`400`):**
  - En **`Consola QA`** → bloque **3** → pestaña **`PATCH`** → tocá **`Probar PATCH {} (400)`**.
  - **Esperado:** **`HTTP 400 DATOS_INVALIDOS`** (Zod exige al menos `fechaHora`, `zonaHoraria` o `tipoVehiculo`).
- [ ] **6.4 Auditoría `RESERVA_MODIFICADA` (`RF-9.12`):**
  - En bloque **3** → pestaña **`Historial`** → tocá **`GET /reservas/:id/historial`**.
  - **Esperado:** se ve el evento `RESERVA_MODIFICADA` con `valorAnterior` (`AUTO`, `1000`) y `valorNuevo` (`MOTO`, `600`).

---

## Turno 7 — Teo (Cancelación en término y tardía M7 `RF-9.7`, Concurrencia Lua `2x Cancelar`, Playwright & Jest)

> Con sesión **`cliente1`**. **No canceles la Reserva A**; creamos **Reserva C** y **Reserva B**.

- [ ] **7.1 Cancelación en término (`SIN_CARGO`):**
  - En **`Vista Cliente`** creá **Reserva C** con **`En 2 horas`**, **`Auto`**.
  - En **Mis viajes**, tocá **`Cancelar`** sobre **Reserva C** → confirmá con cualquier motivo.
  - **Esperado:** **`HTTP 200`**, estado **`Cancelada`**, NO genera fila en `pagos` de M7, y llega email de cancelación a **Mailpit (`:8025`)**.
- [ ] **7.2 Cancelación tardía real contra M7 (`+40 min` → cargo real `800 ARS`):**
  - En **`Vista Cliente`** creá **Reserva B** tocando origen/destino, **`Auto`** y el acceso rápido **`En 40 min`** *(menos de 60 min)*.
  - Tocá **`Cancelar`** sobre **Reserva B** → **verificar el cartel amarillo de advertencia** (< 60 min) → elegí motivo **`Cambió mi horario`** → **`Confirmar cancelación`**.
  - Verificá en la base real de **M7** que se registró el cobro:
    ```bash
    docker compose -f docker-compose.pruebas.yml exec -T m7-db psql -U m7 -d m7 \
      -c "SELECT reserva_id, concepto, monto, estado FROM pagos ORDER BY creado_en DESC LIMIT 5;"
    ```
  - **Esperado:** fila **`cargo_cancelacion | 800.00 | pendiente`** asociada al UUID de **Reserva B**!
- [ ] **7.3 Concurrencia `2x Cancelar en paralelo` (Lock Redis NX + Lua + `UPDATE` condicional `RNF-08`):**
  - Creá otra reserva rápida en **`Consola QA`** (`Nuevo UUID`, `+2 hs`, `POST /reservas`), seleccionala de la lista (bloque 2), andá a bloque **3** → pestaña **`Cancelar`** → clic en **`2x Cancelar en paralelo`**.
  - **Esperado:** en **`4. Inspector HTTP y Headers`** una petición da **`HTTP 200`** y la otra **`HTTP 409 CONFLICTO`**.
- [ ] **7.4 Suites automáticas (Jest + Playwright E2E) en `2026-08-TPI`:**
  ```bash
  cd /home/ArchTydas/UTN/3ro/Desarrollo/TPIposta/2026-08-TPI
  npm test
  npm run test:e2e
  ```
  - **Esperado:** **`16/16` suites · `128/128` tests Jest** y **`5/5` Playwright E2E** en verde.

---

## Turno 8 — Gus (`POST /reservas/:id/activar` hacia M5 real, Idempotencia, Cierre `CONDUCTOR 200` y `DB_SSL`)

> Logueate en `http://localhost:5173/` con **`operador1`** / `operador1-contrasena-de-desarrollo`.

- [ ] **8.1 Consultar reservas de cliente como `OPERADOR`:**
  - En **`Vista Cliente`** → **Mis viajes**, probá la barra **`Consultar por cliente (Operador / Servicio)`**: pegá `c1e00000-0000-4000-8000-000000000001` y tocá **`Buscar`**.
  - O en **`Consola QA`** bloque **2**: borrá el campo `clienteId` y tocá **`GET /reservas`** → seleccioná **Reserva A**.
- [ ] **8.2 Activación real hacia M5 (`/api/v1/solicitudes/desde-reserva`):**
  - En **`Consola QA`** bloque **3** → pestaña **`Activar y Webhook M5`** → tocá **`POST /activar (M5 real)`** *(o desde `Vista Cliente` botón `Activar en M5`)*.
  - **Esperado:** **`HTTP 200 OK`**, aparece **`solicitudDespachoId`** UUID real generado por M5 en MySQL. **¡Copiá ese UUID para el Turno 9 de Sol!**
  - Verificá en logs de M5 que la recibió y creó la solicitud en MySQL:
    ```bash
    docker compose -f docker-compose.pruebas.yml logs --tail=20 m5-despacho | grep "desde-reserva"
    ```
- [ ] **8.3 Idempotencia en activación (`RNF-08`):**
  - Volvé a apretar **`POST /activar (M5 real)`** sobre **Reserva A** (y podés probar **`2x Activar en paralelo`** sobre otra reserva `CONFIRMADA`).
  - **Esperado:** devuelve **`HTTP 200`** con **exactamente el mismo `solicitudDespachoId`** sin duplicar registros en M5 (en `2x paralelo`, una entra `200` y la otra recibe `409`/mismo resultado idempotente por lock Redis).
- [ ] **8.4 Cierre Anti-IDOR de Gianna (`CONDUCTOR 403 → 200`):**
  - Cambiá de sesión a **`conductor1`** (`conductor1-contrasena-de-desarrollo`).
  - En **`Consola QA`** bloque **2** pegá **`ID_A`** en **`Consultar por ID (UUID)`** → **`GET /:id`**.
  - **Esperado:** ahora sí responde **`HTTP 200 OK`** porque **Reserva A** ya tiene `solicitudDespachoId` asignado.
- [ ] **8.5 Preparación Cloud (`DB_SSL`) y verificación en vivo (Render + Neon PostgreSQL TLS):**
  - En código (`2026-08-TPI/src/config/env.ts` L19–L22 y `src/config/database.ts`), `DB_SSL=true` o `?sslmode=require` habilita TLS automáticamente con timeout de conexión 5s.
  - Verificá el despliegue Cloud en vivo (misma imagen Docker en **Render** + **Neon PostgreSQL**, sin bypass de seguridad):
    ```bash
    curl -si https://two026-08-tpi-m9-reservas.onrender.com/health
    curl -s -o /dev/null -w "Swagger: HTTP %{http_code}\n" -L https://two026-08-tpi-m9-reservas.onrender.com/docs
    curl -s -o /dev/null -w "Sin token: HTTP %{http_code}\n" https://two026-08-tpi-m9-reservas.onrender.com/reservas
    ```
  - **Esperado:** `/health` devuelve **`HTTP/2 200`** con `"database":"connected"` y header `strict-transport-security: max-age=31536000; includeSubDomains`; `/docs` devuelve `200`; `/reservas` sin JWT devuelve **`HTTP 401`**.
  - *(Nota de navegador: si abrís `https://two026-08-tpi-m9-reservas.onrender.com/` en la UI y `/health` da `RED ERROR` / `HTTP 0`, pausá el AdBlock / bloqueador de trackers para ese dominio).*

---

## Turno 9 — Sol (Webhook Idempotente M5 `POST /reservas/:id/despacho` + Historial Inmutable `RF-9.12`)

> Para este turno necesitás el **`JWT SERVICIO M5`** (`grupo-04` con roles `solicitud-be` y `SERVICIO`) que imprime `./seed-integracion.sh`.

- [ ] **9.1 Verificar rechazo `403` si NO sos servicio M5:**
  - Con `operador1` todavía conectado, tocá **`POST /despacho (solicitud-be / SERVICIO)`** → debe responder **`HTTP 403`**.
- [ ] **9.2 Conectar token real M2M `grupo-04` (`solicitud-be` / `SERVICIO`):**
  - Abrí **`Conectar sesión`** → pegá el **`JWT SERVICIO M5`** en **`Token JWT manual (Bearer)`** → **`Usar este token`**.
  - *(Si venció el token o no lo tenés a mano, sacá uno fresco con: `curl -s -X POST "http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/token" -d "grant_type=client_credentials&client_id=grupo-04&client_secret=c91a5d72-3e84-4b16-8f20-a6d9c713e542" | node -e "console.log(JSON.parse(require('fs').readFileSync(0,'utf8')).access_token)"`)*
- [ ] **9.3 Validación de `solicitud_id` incompatible (`409 CONFLICTO`, OpenAPI `0.2.0`):**
  - En **`Consola QA`** bloque **3** (con **Reserva A** seleccionada) → pestaña **`Activar y Webhook M5`**:
  - Dejá en `solicitud_id` otro UUID distinto (`00000000-0000-4000-8000-000000000999`) y tocá **`POST /despacho (solicitud-be / SERVICIO)`**.
  - **Esperado:** **`HTTP 409 CONFLICTO`** (no coincide con el `solicitudDespachoId` guardado).
- [ ] **9.4 Webhook `CONFIRMADA → ACTIVADA` + Idempotencia (`200` + `200`):**
  - Pegá en `solicitud_id` el **`solicitudDespachoId` real** copiado por Gus, dejá `CONFIRMADA (a ACTIVADA)` y tocá **`POST /despacho (solicitud-be / SERVICIO)`**.
  - **Esperado:** **`HTTP 200 OK`**, la **Reserva A** pasa a estado **`ACTIVADA`**.
  - Tocá **`POST /despacho`** una segunda vez con los mismos datos → **Esperado:** **`HTTP 200 OK`** idempotente sin duplicar el historial.
- [ ] **9.5 Verificar bloqueo de modificación post-activación (`409`):**
  - Volvé con sesión **`cliente1`**, seleccioná **Reserva A** (ya `ACTIVADA`) e intentá hacer **`PATCH`** → **Esperado:** **`HTTP 409`** (no se puede reprogramar un viaje ya activado).
- [ ] **9.6 Camino alternativo `VENCIDA` en webhook (opcional):**
  - Si activás otra reserva nueva en M5, al esperar ~3 min sin M3 conectado, el propio M5 (`busquedaAgotada.js`) llama solo al webhook `POST /despacho` con `resultado: "VENCIDA"` (o podés simularlo directo con `VENCIDA (a VENCIDA)` + su `solicitudDespachoId`).
- [ ] **9.7 Auditoría / Historial Inmutable (`GET /reservas/:id/historial`):**
  - En **`Consola QA`** pestaña **`Historial`** → **`GET /reservas/:id/historial`** (o botón **`Historial`** en `Vista Cliente`).
  - **Esperado:** devuelve todos los hitos en orden cronológico (`RESERVA_CREADA` → `RESERVA_MODIFICADA` → `RESERVA_ACTIVADA` / despacho, con actor y detalles JSON).

---

## Turno 10 — Agustín (`ReservationScheduler` automático + RabbitMQ `movilidad.eventos` + M8 Notificaciones)

- [ ] **10.1 Inspeccionar RabbitMQ en vivo (`http://localhost:15672/`):**
  - Entrá con `guest` / `guest` → pestaña **`Exchanges`** → clic en **`movilidad.eventos`** (tipo `topic`).
  - Pestaña **`Queues and Streams`** → clic en **`m8_notifications_queue`** → verificar los bindings (`reserva.*`) y las tasas de mensajes publicados/consumidos tras las pruebas anteriores.
- [ ] **10.2 Inspeccionar bandeja real de M8 en Mailpit (`http://localhost:8025/`):**
  - Verificar que llegaron los correos HTML reales para `cliente1@ejemplo.test` (confirmada, modificada, cancelada, activada) generados por `2026-10-TPI`.
- [ ] **10.3 Probar los 3 ciclos automáticos de `ReservationScheduler` (corre cada 30s):**
  > Creamos una reserva limpia **`ID_S`** (como `cliente1`, `+2 hs`) y vamos moviendo su `fecha_hora` en `m9-db` para disparar cada ventana automática del scheduler sin esperar horas:

  1. **Recordatorio único (`RF-9.8` — ventana `< 60 min`, 1 sola vez):**
     ```bash
     ID_S="<UUID_RESERVA_NUEVA>"
     docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
       -c "UPDATE reservas SET fecha_hora = NOW() + INTERVAL '50 minutes' WHERE id = '$ID_S';"
     sleep 35
     docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
       -c "SELECT id, estado, recordatorio_enviado_en, solicitud_despacho_id FROM reservas WHERE id = '$ID_S';"
     ```
     - **Esperado:** `recordatorio_enviado_en` deja de ser `NULL` y llega **1 solo** email de recordatorio a Mailpit (aunque esperes otro tick de 30s no se repite gracias al `UPDATE` atómico `WHERE recordatorio_enviado_en IS NULL`).

  2. **Auto-activación automática hacia M5 (`RF-9.9` — ventana `< 20 min`):**
     ```bash
     docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
       -c "UPDATE reservas SET fecha_hora = NOW() + INTERVAL '10 minutes' WHERE id = '$ID_S';"
     sleep 35
     docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
       -c "SELECT id, estado, solicitud_despacho_id FROM reservas WHERE id = '$ID_S';"
     ```
     - **Esperado:** `solicitud_despacho_id` queda completo automáticamente (M9 invocó a M5 en segundo plano usando token M2M `grupo-08`).

  3. **Expiración automática (`RF-9.11` — fecha pasada sin despacho → `VENCIDA`):**
     ```bash
     # Crear otra reserva ID_V (o limpiar solicitud_despacho_id de una de prueba) y pasar su hora al pasado:
     ID_V="<UUID_OTRA_RESERVA_CONFIRMADA>"
     docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
       -c "UPDATE reservas SET fecha_hora = NOW() - INTERVAL '5 minutes', solicitud_despacho_id = NULL WHERE id = '$ID_V';"
     sleep 35
     docker compose -f docker-compose.pruebas.yml exec -T m9-db psql -U postgres -d m9_reservas \
       -c "SELECT id, estado FROM reservas WHERE id = '$ID_V';"
     ```
     - **Esperado:** `estado` pasa automáticamente a **`VENCIDA`** y se registra `RESERVA_VENCIDA` en historial + RabbitMQ + Mailpit.

---

## Cierre de la Sesión de Pruebas

Cuando terminen de validar los 10 turnos en Discord:

```bash
cd /ruta/a/Pruebas-Integracion
docker compose -f docker-compose.pruebas.yml down -v
```
