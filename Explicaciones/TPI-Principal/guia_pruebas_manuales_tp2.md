# Guía Completa de Pruebas Manuales — M9 + Integración Real con los 5 Módulos (TP2)

**Objetivo:** Verificar en vivo, en una sola pasada, tanto todo lo propio de nuestro **Módulo 9** (Keycloak JWKS, OAuth2 M2M, Redis, RabbitMQ, Scheduler RF-9.8/9.9/9.11, Concurrencia RNF-08, Circuit Breaker RNF-13, REST DS-04, Observabilidad RNF-14) como la **integración real punta a punta con los 5 módulos externos** (**M2-G1, M4-G14, M5-G4, M7-G6 y M8-G10**) usando el frontend de M9 en `http://localhost:8089/`.

---

## 0. Cómo levantar el entorno de pruebas

### Modo 1 — Stack Completo con los 6 Módulos Reales (RECOMENDADO)
Permite probar todo M9 **y** las 5 integraciones reales de una sola vez (sin modificar ni una línea de los repos ajenos).

> Si todavía no bajaste los 5 repos ni copiaste los 4 archivos de Docker, seguí primero [Pruebas/README.md](../../Pruebas/README.md).

```bash
# 1. Asegurarse de tener 2026-08-TPI en la rama integracion/contratos-reales
cd /ruta/a/2026-08-TPI
git checkout integracion/contratos-reales

# 2. Levantar los 6 módulos reales + 6 BDs + Redis + RabbitMQ + Mailpit + jwks-mock
cd /ruta/a/Pruebas-Integracion
docker compose -f docker-compose.pruebas.yml up --build -d

# 3. Esperar ~15s a que M5 (MySQL/Prisma) y M8 (Postgres/Prisma) terminen db push y correr el seed
./seed-integracion.sh
```

**URLs que quedan activas:**
* **Frontend M9 (consola de pruebas):** http://localhost:8089/
* **Swagger UI M9:** http://localhost:8089/docs
* **Bandeja de emails reales de M8 (Mailpit):** http://localhost:8025/
* **Panel web de RabbitMQ:** http://localhost:15672/ (`guest` / `guest`)
* **Swaggers de los otros módulos:** M2 (`:8082/docs`), M4 (`:8084/docs`), M7 (`:8087/docs`), M8 (`:8088/api/v1/health`), M5 (`:8085/health/ready`)

### Modo 2 — M9 Aislado con Mocks Internos (solo para 2 casos puntuales)
Usalo únicamente para los 2 casos que hoy dependen de comportamiento aún no implementado por otros grupos (cancelación tardía en M7-G6 y fuera de cobertura en M4-G14), o para acelerar ventanas del Scheduler:
```bash
cd 2026-08-TPI
docker compose up -d db redis rabbitmq
node k6/jwks-mock.js   # en otra terminal
USE_EXTERNAL_MOCKS=true \
DATABASE_URL=postgresql://postgres:postgres@localhost:5432/m9_reservas \
REDIS_URL=redis://localhost:6379 \
RABBITMQ_URL=amqp://guest:guest@localhost:5672 \
KEYCLOAK_ISSUER=http://localhost:8080/realms/ds-2026-realm \
KEYCLOAK_JWKS_URI=http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/certs \
KEYCLOAK_TOKEN_URI=http://localhost:8080/realms/ds-2026-realm/protocol/openid-connect/token \
KEYCLOAK_CLIENT_SECRET=mock-secret \
npm run dev
```

---

## 1. Tokens JWT para las pruebas

Al correr `./seed-integracion.sh` ya te imprime los 3 principales:
* **`JWT CLIENTE ACTIVO`** (`sub = 11111111-1111-4111-8111-111111111111`, registrado `ACTIVO` en M2-G1)
* **`JWT CLIENTE BLOQUEADO`** (`sub = 22222222-2222-4222-8222-222222222222`, registrado `BLOQUEADO` en M2-G1)
* **`JWT OPERADOR`** (`sub = 99999999-9999-4999-8999-999999999999`, rol `OPERADOR`)

Para los tests extra de RBAC / Anti-IDOR / M2 `404`, generá estos 4 tokens en la terminal:
```bash
# Otro cliente (no existe en M2 -> sirve para probar 403 en idempotencia y 404 en M2)
curl -s "http://localhost:8080/token?sub=33333333-3333-4333-8333-333333333333&roles=CLIENTE" | node -e "console.log(JSON.parse(require('fs').readFileSync(0,'utf8')).token)"

# CONDUCTOR (anti-IDOR)
curl -s "http://localhost:8080/token?sub=conductor-01&roles=CONDUCTOR" | node -e "console.log(JSON.parse(require('fs').readFileSync(0,'utf8')).token)"

# Servicio autorizado para webhook M5 (solicitud-be)
curl -s "http://localhost:8080/token?sub=m5-svc&roles=solicitud-be" | node -e "console.log(JSON.parse(require('fs').readFileSync(0,'utf8')).token)"

# Servicio NO autorizado para webhook M5 (tarifas-be -> debe dar 403)
curl -s "http://localhost:8080/token?sub=m7-svc&roles=tarifas-be" | node -e "console.log(JSON.parse(require('fs').readFileSync(0,'utf8')).token)"
```

> **Tip del Frontend:** En la sección 5 (*Inspector HTTP*), los logs nuevos aparecen **arriba de todo** (`prepend`), así que siempre mirá la primera entrada de arriba.

---

## 2. Checklist Paso a Paso (M9 + 5 Módulos Reales)

### Bloque A — Salud e Infraestructura (`RNF-04`, `RNF-14`)
1. Confirmar que `./seed-integracion.sh` devolvió **`HTTP 200` en los 7 servicios** (`jwks-mock`, M2, M4, M5, M7, M8, M9) y **`HTTP 201`** en los 5 seeds.
2. En `http://localhost:8089/`, tocá **`GET /health`**:
   * Esperado: `200 OK`, `database: "connected"`, `redis: "connected"`, `rabbitmq: "connected"`, más el header `X-Request-Id`.
3. *(Opcional — degradación elegante)*: si tirás `docker stop pruebas-integracion-rabbitmq-1` y volvés a consultar `/health`, debe mostrar `rabbitmq: "offline"` y las reservas **siguen funcionando** (luego levantalo con `docker start pruebas-integracion-rabbitmq-1`).

---

### Bloque B — Integración Real `M9 → M2 + M4 + M7 + M8` (`RF-9.1` a `RF-9.5`)
1. **Camino feliz completo (4 módulos reales en 1 request):**
   * Pegá el **`JWT CLIENTE ACTIVO`** (`11111111-...`).
   * Dejá `+2 hs (normal)`, vehículo `AUTO`, y tocá **`POST /reservas`**.
   * **Verificar:**
     * `HTTP 201`, header `Location: /reservas/<uuid>`, estado `CONFIRMADA`.
     * `tarifaEstimada: 5120` y `moneda: "ARS"` — prueba **M4-G14 real** (`6.8 km / 18 min`) + **M7-G6 real** (`1500 + 6.8*400 + 18*50 = 5120`).
     * `condicionesTarifa: "Tarifa calculada por M7 según regla vigente."`.
2. **Notificación real en M8-G10 (Mailpit):**
   * Abrí **http://localhost:8025/**.
   * **Verificar:** Llegó el correo HTML *"Reserva de viaje confirmada"* enviado por **M8-G10** con el ID de la reserva, origen, destino e importe `ARS 5120`.
3. **Rechazo por cliente bloqueado en M2-G1 (`422`):**
   * Pegá el **`JWT CLIENTE BLOQUEADO`** (`22222222-...`), tocá *Nueva clave*, y enviá `POST /reservas`.
   * **Verificar:** **M2-G1** responde `estado: "BLOQUEADO"` y M9 rechaza con **`HTTP 422`** (sin crear reserva ni enviar mail).
4. **Cliente inexistente en M2-G1 (`404`):**
   * Pegá el token del cliente `33333333-...` (no creado en M2), tocá *Nueva clave*, y enviá `POST /reservas`.
   * **Verificar:** **M2-G1** responde `404` y M9 devuelve **`HTTP 404 Cliente no encontrado`**.

---

### Bloque C — Seguridad JWKS RS256, RBAC y Anti-IDOR (`RNF-12`)
1. **Sin token (`401`):** Tocá *Limpiar token* → `POST /reservas` → **`401 NO_AUTENTICADO`**.
2. **Token adulterado (`401`):** Pegá el `JWT CLIENTE ACTIVO` y cambiá 1 letra del final → **`401`** (firma RS256 inválida contra JWKS).
3. **Bypass de idempotencia cerrado (`403`):**
   * Con `JWT CLIENTE ACTIVO`, creá una reserva (queda guardada la `claveIdempotencia`).
   * Cambiá al token de `33333333-...`, tocá *Reusar última clave*, poné en `clienteId` el valor `11111111-1111-4111-8111-111111111111` (el dueño original) y enviá `POST /reservas` → debe dar **`403`** (NO devuelve la reserva ajena).
4. **Anti-IDOR en `CONDUCTOR` (`403` → `200`):**
   * Con el token de `CONDUCTOR`, hacé `GET /reservas/:id` sobre una reserva `CONFIRMADA` que todavía **no** fue activada en M5 → **`403`**.
   * Activá esa reserva en el Bloque E (con `JWT OPERADOR`).
   * Volvé al token de `CONDUCTOR` y repetí `GET /reservas/:id` → ahora sí devuelve **`200`**.
5. **Mínimo privilegio en Webhook M5 (`403` vs `200`):**
   * Con token `tarifas-be`, dispará `POST /despacho` → **`403`**.
   * Con token `solicitud-be`, dispará `POST /despacho` (`CONFIRMADA`) → **`200`** y pasa a `ACTIVADA`.

---

### Bloque D — Estándares REST, Validaciones, PATCH y Cancelación (`DS-04`, `RF-9.2`, `RF-9.6`, `RF-9.7`, `RF-9.12`)
1. **Idempotencia (`200` y `409`):**
   * Con `JWT CLIENTE ACTIVO`, tocá *Reusar última clave* sin cambiar datos → **`200`** con el mismo UUID.
   * Sin cambiar la clave, cambiá `tipoVehiculo` a `MOTO` → **`409 CONFLICTO_IDEMPOTENCIA`**.
2. **Validaciones de negocio:**
   * Preset *origen=destino* → **`400 ORIGEN_DESTINO_IGUALES`**.
   * Preset *+15 min* → **`422`** (anticipación menor a 30 min).
   * En *Consultar por ID*, escribí `hola123` → **`400 ID_INVALIDO`**.
   * *(Nota: el preset "fuera cobertura" solo dispara `422` en Modo 2 con mock M4, porque M4-G14 hoy devuelve `6.8 km` fijo).*
3. **Paginación (`DS-04`):** Creá al menos 3 reservas con el cliente activo, poné `page=1`, `size=2` y tocá `GET /reservas` → verificá 2 ítems y headers `x-total-count`, `x-page: 1`, `x-page-size: 2`, `x-total-pages: 2`. Probá `size=999` → **`400`**.
4. **PATCH real con recotización en M7-G6 + Mail en M8-G10 (`RF-9.6`, `RF-9.12`):**
   * Tocá *Probar PATCH vacío {}* → **`400`**.
   * Con **`JWT OPERADOR`**, modificá `tipoVehiculo` a **`MOTO`** y `zonaHoraria` a `America/Argentina/Cordoba` → **`200`**.
   * **Verificar:**
     * La tarifa bajó a **`3140 ARS`** (`900 + 6.8*250 + 18*30`, calculado por **M7-G6 real** con la regla `moto`).
     * En *GET Historial* figura `rolActor: "OPERADOR"`, `valorAnterior` y `valorNuevo`.
     * En **Mailpit (`:8025`)** cayó el mail *"Reserva de viaje modificada"* de **M8-G10**.
5. **Cancelación en término (`RF-9.7`):**
   * Sobre una reserva `+2 hs` (`CONFIRMADA`), andá a *POST Cancelar* y tocá `POST /cancelar` → **`200`**, estado `CANCELADA`, `estadoFinanciero: "SIN_CARGO"` en historial y mail *"Reserva cancelada"* en **Mailpit**.
   * Intentá modificarla o cancelarla de nuevo → **`409`**.
   * *(Nota cancelación tardía `+40 min`: M7-G6 todavía no implementó `POST /api/v1/cargos-cancelacion` en su repo, por lo que en Modo 1 devolverá `404` de M7; para verificar el cálculo de cargo del 30% hoy, probalo en Modo 2 con `USE_EXTERNAL_MOCKS=true`).*

---

### Bloque E — Integración Real `M9 ↔ M5-G4` (Activación, Idempotencia y Webhook `RF-9.9` a `RF-9.11`)
1. Creá una reserva nueva `+2 hs` con `JWT CLIENTE ACTIVO`.
2. Pegá el **`JWT OPERADOR`**, seleccioná esa reserva y andá a la pestaña **Activar & Webhook M5**.
3. Tocá el botón azul **`POST /activar (OPERADOR/SERVICIO)`**:
   * **Verificar:** `HTTP 200` y en `solicitudDespachoId` aparece un UUID real generado por **M5-G4** (ya no dice `sin enviar`).
   * **Comprobar en MySQL/API de M5-G4:** en tu terminal, corré:
     ```bash
     docker compose -f docker-compose.pruebas.yml logs --tail=20 m5-despacho
     ```
     Vas a ver el `POST /solicitudes/desde-reserva -> 201` procesado por M5-G4.
4. **Idempotencia estricta (`RF-9.10`):**
   * Volvé a apretar **`POST /activar (OPERADOR/SERVICIO)`** sobre la misma reserva.
   * **Verificar:** `HTTP 200` mucho más rápido (~30-40 ms) devolviendo **exactamente el mismo `solicitudDespachoId`**, sin volver a crear solicitud en M5.
5. **Webhook `POST /despacho` y guarda de máquina de estados (`RF-9.11`):**
   * Cambiá al token `solicitud-be`, pegá ese `solicitudDespachoId` en el campo `solicitud_id` del simulador de webhook, elegí `CONFIRMADA (→ ACTIVADA)` y tocá **`POST /despacho`** → **`200`**, pasa a `ACTIVADA` y cae el mail *"Tu reserva programada fue activada en despacho"* en **Mailpit**.
   * Repetí el mismo webhook → **`200` idempotente** (*"Aviso ya procesado previamente"*).
   * Probá mandar `POST /despacho` sobre una reserva ya **`CANCELADA`** → **`409 ESTADO_INVALIDO`** (no sobrescribe estados finales).

---

### Bloque F — Concurrencia y Locks Distribuidos (`RNF-08`)
1. **Doble cancelación simultánea (`⚡ 2x Cancelar`):**
   * Creá una reserva nueva, andá a *POST Cancelar* y tocá **`⚡ 2x Cancelar en paralelo (RNF-08)`**.
   * **Esperado:** Una devuelve **`200`** y la otra **`409`**. Un solo evento `RESERVA_CANCELADA` en historial y un solo correo en Mailpit.
2. **Doble activación simultánea (`⚡ 2x Activar`):**
   * Creá otra reserva, cambiá a `JWT OPERADOR`, andá a *Activar & Webhook M5* y tocá **`⚡ 2x Activar en paralelo (RNF-08)`**.
   * **Esperado:** Ambas terminan con el **mismo `solicitudDespachoId`** (o una `200` y la otra `409` en vuelo), creando **una sola solicitud** en M5-G4.

---

### Bloque G — Redis Caché Compartido (`RNF-11`)
Con el stack de 6 módulos corriendo:
1. Hacé `GET /reservas/:id` desde el frontend y mirá las claves reales dentro de Redis:
   ```bash
   docker exec -it pruebas-integracion-redis-1 redis-cli KEYS "*"
   ```
   **Esperado:** Vas a ver claves `cache:m7:tarifa:AUTO:...` (TTL ~600s) y `cache:reserva:<uuid>` (TTL ~60s), además de claves `idem:evento:*` de M8-G10.
2. Hacé un `PATCH` o `POST /cancelar` sobre esa reserva y repetí `KEYS "cache:reserva:*"`:
   **Esperado:** La clave `cache:reserva:<uuid>` fue invalidada inmediatamente.

---

### Bloque H — RabbitMQ Mensajería Asíncrona (`RNF-10`)
1. Entrá a **http://localhost:15672/** (`guest` / `guest`).
2. En **Exchanges**, verificá que existe el exchange topic durable **`reservas.events`**.
3. Para inspeccionar los mensajes publicados por M9:
   * En **Queues**, creá una cola temporal `debug-m8`.
   * Entrá a `debug-m8` → **Bindings** → bindeala al exchange `reservas.events` con routing key **`reserva.#`**.
4. Creá, modificá y cancelá una reserva en el frontend → volvé a `debug-m8` → **Get messages**:
   * Verás los eventos en formato oficial `EventoEntrada` (`eventoId`, `tipo`, `origen: "M9"`, `reservaId`, `destinatarios`, `detalle`, `requestId`) con routing keys `reserva.confirmada`, `reserva.modificada`, `reserva.cancelada`.

---

### Bloque I — Circuit Breaker y Recuperación Real (`RNF-13`)
Con el stack real de 6 módulos esto se prueba en vivo **apagando un módulo de verdad**:
1. Apagá M4-G14:
   ```bash
   docker stop pruebas-integracion-m4-ubicacion-1
   ```
2. En el frontend dispará `POST /reservas` **5 veces seguidas** (cambiando clave de idempotencia):
   * **Intentos 1 a 5:** Tardan un poco (backoff exponencial + retry de GET) y devuelven **`503 Dependencia no disponible`**.
   * En `docker compose -f docker-compose.pruebas.yml logs --tail=20 m9-backend` aparece `[CircuitBreaker] Circuito ABIERTO para http://m4-ubicacion:3000`.
   * **Intento 6:** Falla en **< 10 ms** (*fail-fast* sin intentar red).
3. Volvé a encender M4-G14:
   ```bash
   docker start pruebas-integracion-m4-ubicacion-1
   ```
4. Esperá **15 segundos** (`resetTimeout`) y dispará `POST /reservas`:
   * **Esperado:** Pasa a `SEMI-ABIERTO` → vuelve a responder **`201 CONFIRMADA`** → circuito `CERRADO`.

---

### Bloque J — Scheduler Automático (`RF-9.8`, `RF-9.9`, `RF-9.11`) y Correlación de Logs (`RNF-14`)

Este bloque prueba **dos cosas muy concretas** usando el mismo Docker que ya tenés levantado (sin abrir otras terminales):

#### J.1 — Trazabilidad cruzada con `X-Request-Id` (`RNF-14`)
Sirve para comprobar que si seguís una operación con un ID propio, podés rastrear qué pasó en M9 y en los otros módulos.
1. En el frontend, tocá el botón de sesión arriba a la derecha → desplegá **"Generar token local con jwks-mock y X-Request-Id"** → escribí `prueba-pablo-01` en **`X-Request-Id manual (opc.)`** → cerrá el modal.
2. Creá una reserva cualquiera (`+2 hs`).
3. En tu terminal corré:
   ```bash
   docker compose -f docker-compose.pruebas.yml logs m9-backend m2-clientes m7-tarifas | grep prueba-pablo-01
   ```
   **Esperado:** Aparece el mismo ID `prueba-pablo-01` en los logs JSON estructurados de M9 y en las consultas que M9 les envió a M2 y M7. *(Cuando termines, borrá el campo `X-Request-Id manual` para que vuelva a autogenerar UUIDs).*

---

#### J.2 — Scheduler Automático (`RF-9.8`, `RF-9.9`, `RF-9.11`) en 90 segundos
**Qué es:** M9 tiene un reloj interno que corre solo cada **30 segundos** y hace 3 tareas automáticas sin que nadie apriete ningún botón:
* **Recordatorio (`RF-9.8`):** si a una reserva `CONFIRMADA` le faltan **≤ 60 min**, manda sola el mail de recordatorio a M8 (una sola vez).
* **Activación automática (`RF-9.9`):** si le faltan **≤ 20 min**, llama sola a **M5-G4** para buscar conductor.
* **Vencimiento automático (`RF-9.11`):** si ya pasó la hora del viaje (`fecha_hora < NOW()`) y nunca se activó en M5, la pasa sola a **`VENCIDA`** y avisa a M8.

**Cómo probar las 3 cosas en vivo en tu Docker actual:**

1. **Probar Recordatorio automático (`RF-9.8`):**
   * En el frontend (con `JWT CLIENTE ACTIVO`), creá una reserva usando el botón **`⚡ En 40 min`** (como 40 ≤ 60 min, ya entra sola en ventana de recordatorio).
   * Copiá su UUID (`<UUID_1>`).
   * **Esperá 30 segundos** y mirá **Mailpit (`http://localhost:8025/`)** → te tiene que caer solo un correo nuevo **"Recordatorio de tu reserva programada"** generado por **M8-G10** (y en el historial de la reserva aparece `RESERVA_RECORDATORIO`).

2. **Probar Activación automática en M5 (`RF-9.9`):**
   * Como la API no deja crear una reserva a 10 minutos vista (exige mín. 30 min), le adelantamos la hora en Postgres a `<UUID_1>` para simular que el reloj avanzó y faltan 10 minutos:
     ```bash
     docker exec -i pruebas-integracion-m9-db-1 psql -U postgres -d m9_reservas -c "UPDATE reservas SET fecha_hora = NOW() + INTERVAL '10 minutes' WHERE id = '<UUID_1>';"
     ```
   * **Esperá 30 segundos** y tocá **↻ Actualizar** en el frontend → la reserva pasa sola a mostrar **`Despacho enviado`** con un `solicitudDespachoId` real creado en **M5-G4** (sin que ningún operador haya apretado *Activar*).

3. **Probar Vencimiento automático (`RF-9.11`):**
   * Creá otra reserva nueva `+2 hs` y copiá su UUID (`<UUID_2>`).
   * Simulá en Postgres que ya pasó la hora del viaje sin despacharse:
     ```bash
     docker exec -i pruebas-integracion-m9-db-1 psql -U postgres -d m9_reservas -c "UPDATE reservas SET fecha_hora = NOW() - INTERVAL '5 minutes' WHERE id = '<UUID_2>';"
     ```
   * **Esperá 30 segundos** y tocá **↻ Actualizar** en el frontend → cambia sola a **`⌛ Vencida`** y en **Mailpit (`http://localhost:8025/`)** te cae el mail **"Reserva vencida sin disponibilidad"** de **M8-G10**.

---

#### J.3 — Observabilidad Grafana / Tempo / Loki *(opcional)*
El `docker-compose.pruebas.yml` no incluye Grafana para no comerte más RAM. Si querés ver los dashboards de métricas y trazas de 5to año, se levanta aparte `docker compose -f docker-compose.otel.yml up -d` desde `2026-08-TPI` y se abre **http://localhost:3005/** (`admin` / `admin`) → Dashboard **`M9 - Reservas de Viajes`**.
