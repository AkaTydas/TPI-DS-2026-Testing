# Guía Práctica de Clics del Frontend — Módulo 9 (Grupo 8)

> **Para qué sirve esta guía:** Paso a paso exacto de qué tocar en el navegador sobre la interfaz final de **M9 Reservas** (versión estilizada sin emojis, con **Vista Cliente** limpia y **Consola QA** técnica) para probar por tu cuenta o ir operando la demo en vivo mientras cada integrante defiende su turno.

---

## 0. Cómo abrir el Frontend (con Docker o SIN contenedores)

### Opción A — Con Docker Compose / Backend normal
1. Levantá el stack (`docker compose up -d --build`, ver [chuleta_comandos_coloquio.md](./chuleta_comandos_coloquio.md)).
2. Abrí en el navegador: **`http://localhost:8089/`**
3. Si usás el generador local de tokens (`k6/jwks-mock.js`), su URL por defecto ya coincide: **`http://localhost:8080`**.

### Opción B — SIN Docker ni contenedores (solo Node, ideal para probar rápido)
Desde `/home/ArchTydas/UTN/3ro/Desarrollo/TPIposta/2026-08-TPI`:
```bash
npx ts-node tests/e2e/e2e-server.ts
```
1. Abrí en el navegador: **`http://127.0.0.1:18089/`**
2. En el modal **Sesión de usuario**, cuando generes tokens locales, cambiá el campo **`JWKS Mock URL`** a **`http://127.0.0.1:18080`**.
3. Todo corre en memoria (PostgreSQL/Redis/M2/M4/M5/M7/M8 simulados) — cuando terminás apretás `Ctrl + C`.

### Opción C — Con los 7 módulos reales + Keycloak M1 (`Pruebas/`)
Si levantaste el entorno completo de integración real siguiendo [Pruebas/README.md](../Pruebas/README.md) (`docker-compose.pruebas.yml` + `./seed-integracion.sh`):
1. Abrí **`http://localhost:5173/`** *(Keycloak `m9-front` autoriza el puerto `:5173`, mientras que la API y Swagger siguen en `:8089`)*.
2. Tocá **`Conectar sesión`** → **`Iniciar sesión con Keycloak (M1)`** y logueate con los usuarios reales precargados (`cliente1` / `cliente1-contrasena-de-desarrollo`, `cliente3` bloqueado en M2, `operador1` / `operador1-contrasena-de-desarrollo`, `conductor1` / `conductor1-contrasena-de-desarrollo`).

---

## 1. Anatomía rápida de la pantalla

En la **barra superior** siempre tenés 4 controles:
- **`Vista Cliente` / `Consola QA`**: cambia entre la interfaz amigable para pasajero y el tablero técnico completo.
- **Pill de salud (`Verificando...` / verde / rojo)**: consulta `GET /health` al hacer clic.
- **`API Docs`**: abre Swagger UI (`/docs`) en otra pestaña.
- **`Conectar sesión`**: abre el modal para iniciar sesión con Keycloak o pegar un token JWT y cambiar de rol (`CLIENTE`, `OPERADOR`, `CONDUCTOR`, `SERVICIO`, `solicitud-be`).

Justo debajo aparece el **banner global de estado** (cambia de color según éxito/error y muestra el botón **`Reintentar`** si falla una llamada).

---

## 2. Paso 0: Cómo loguearse y cambiar de rol (`Conectar sesión`)

Antes de crear o consultar viajes tenés que conectarte:

### Camino A — Con Keycloak real (M1 compartido)
1. Clic en **`Conectar sesión`** (arriba a la derecha).
2. Clic en **`Iniciar sesión con Keycloak (M1)`** (usa `GET /config` + Authorization Code + PKCE `S256`).
3. Logueate con tu usuario del realm `ds-2026-realm` y al volver ya queda la sesión activa.

### Camino B — Sin Keycloak externo (con `jwks-mock` local — el más rápido para la demo)
1. Clic en **`Conectar sesión`**.
2. Hacé clic para desplegar **`Generar token local con jwks-mock (puerto 8080) y X-Request-Id`**.
3. Verificá los campos:
   - **`JWKS Mock URL`**: `http://localhost:8080` (o `http://127.0.0.1:18080` si corrés `e2e-server.ts`).
   - **`sub (UUID cliente/actor)`**: dejá `11111111-1111-4111-8111-111111111111` para el cliente principal.
   - **`Rol`**: elegí el rol que necesites (`CLIENTE`, `OPERADOR`, `CONDUCTOR`, `SERVICIO`, `solicitud-be (M5)` o `tarifas-be (probar 403)`).
4. Clic en **`Copiar comando curl`**, pegalo y ejecutalo en la terminal; copiá el token que devuelve (`token`).
5. Pegalo en **`Token JWT manual (Bearer)`** (o tocá **`Pegar portapapeles`**) y tocá **`Usar este token`**.
6. Arriba en el cuadro resumen vas a ver **`Estado`**, **`Usuario (sub)`**, **`Roles`** y **`Expira`**. Cerrá el modal con la **`X`**.
   - **Para cambiar de rol durante la demo:** repetí pasos 1 a 5 sobrescribiendo el token (o tocá **`Cerrar sesión`** primero).

---

## 3. Secuencia exacta de clics para los 10 Turnos del Coloquio

> **Truco para no pisar reservas:** Usamos una **Reserva Principal** (a `+2 horas`, vehículo `Auto`) que pasa por Crear → Consultar → Reprogramar → Activar en M5 → Webhook → Historial, y una **Reserva Secundaria** (a `+40 min`) exclusivamente para que **Teo** muestre la cancelación tardía sin destruir la principal.

---

### Turno 1 — Pablo (`POST /reservas` + Idempotencia `201` / `200` / `409`)
*(Con sesión **`CLIENTE`** en **`Vista Cliente`**)*
1. En el panel izquierdo **Programá un viaje**:
   - En **Punto de partida**, tocá el chip **`UTN FRRe`** (completa dirección y coordenadas).
   - En **Destino**, tocá el chip **`Terminal`**.
   - *(Opcional)* desplegá **`Coordenadas GPS avanzadas`** para mostrar que las coordenadas están ocultas para no abrumar al pasajero, pero siguen viajando en el JSON.
   - En **Categoría de vehículo**, dejá seleccionado **`Auto`**.
   - En accesos rápidos de horario, tocá **`En 2 horas`**.
   - Clic en **`Confirmar reserva`**.
2. **Qué se ve:** Banner verde **`201`**, se asigna ID y aparece la **Reserva Principal** en **Mis viajes** (derecha) en estado **`Confirmada`**.
3. Para demostrar **Idempotencia (`200` y `409`)**:
   - Cambiá arriba a **`Consola QA`**.
   - En el bloque **`1. Crear Reserva (Idempotencia y Validaciones)`**, tocá **`Reusar última clave`** y luego **`POST /reservas`** → responde **`200 OK`** devolviendo el **mismo ID**.
   - Ahora cambiá `destino` dirección o `tipoVehiculo` a `MOTO` sin cambiar `claveIdempotencia (UUID)` y tocá **`POST /reservas`** → responde **`409 CONFLICTO_IDEMPOTENCIA`**.

---

### Turno 2 — Gabi (Keycloak M1, `/config`, PKCE `S256` y RBAC)
1. Mostrá en otra pestaña **`http://localhost:8089/config`** (o `:18089/config`) para exhibir la configuración pública no sensible que alimenta el frontend.
2. En la app, abrí **`Conectar sesión`** en la barra superior.
3. Señalá:
   - El botón **`Iniciar sesión con Keycloak (M1)`** (flujo PKCE `S256`).
   - El bloque superior que decodifica del JWT en vivo: **`Estado`**, **`Usuario (sub)`**, **`Roles`** y **`Expira`**.
   - *(Opcional para probar `403` de rol sin privilegio)*: elegí `tarifas-be (probar 403)` para mostrar después cómo RBAC bloquea rutas que no le corresponden.

---

### Turno 3 — Fabri (Resiliencia `HttpClient`, validaciones M2/M4 y Caché M7)
*(En **`Consola QA`**, sección **`1. Crear Reserva`** y **`4. Inspector HTTP y Headers`**)*
1. Clic en **`Nuevo UUID`** y **`+2 hs (normal)`**.
2. Clic en **`Fuera cobertura (422)`** → **`POST /reservas`** → muestra banner de error **`422`** (M4 rechaza la zona) + tiempo en **`4. Inspector HTTP y Headers`**.
3. Clic en **`Origen=Destino (400)`** → **`POST /reservas`** → muestra **`400 ORIGEN_DESTINO_IGUALES`**.
4. Clic en **`Reset coords`** y en **`4. Inspector HTTP y Headers`** compará la latencia del primer cálculo de tarifa vs el segundo con igual trayecto (sale de **caché Redis M7 TTL 10 min**).

---

### Turno 4 — Gianna / Kiara (`GET /reservas/:id`, Caché Redis 60s y Anti-IDOR `403 → 200`)
*(En **`Consola QA`**, sección **`2. Consultar, Paginar (DS-04) y Redis`**)*
1. Asegurate de tener pegado en **`Consultar por ID (UUID)`** el UUID de la **Reserva Principal** (o hacé clic en la tarjeta de esa reserva dentro de la lista tras pulsar `GET /reservas`).
2. Con sesión **`CLIENTE`**, tocá **`GET /:id`** dos veces seguidas → devuelve **`200 OK`** (el segundo request baja en ms porque entra al hit de **caché Redis 60s**).
3. Abrí **`Conectar sesión`**, generá y aplicá un token con rol **`CONDUCTOR`**.
4. Sin cambiar el UUID de la **Reserva Principal**, tocá de nuevo **`GET /:id`** → devuelve **`403`** (un `CONDUCTOR` no puede espiar reservas confirmadas antes de que se activen en M5). *(Dejala así hasta el Turno 8 de Gus, donde vuelve a dar `200`).*

---

### Turno 5 — Avril (Listado `DS-04`, `X-Request-Id`, `errorHandler`, OTel y `/health`)
*(En **`Consola QA`**)*
1. En la barra superior de salud, tocá **`GET /health`** → muestra las pills **`/health`**, **`PostgreSQL`**, **`Redis`**, **`RabbitMQ`** y el **`X-Request-Id`** correlacionado.
2. Volvé la sesión a **`CLIENTE`** (desde **`Conectar sesión`**) y en la sección **`2. Consultar, Paginar (DS-04) y Redis`**:
   - Verificá `page = 1`, `size = 5` y tocá **`GET /reservas`**.
   - Señalá en **`4. Inspector HTTP y Headers`** las cabeceras `x-total-count`, `x-page`, `x-page-size`, `x-total-pages` y `x-request-id`.
   - Probá **`Siguiente`** / **`Anterior`** para mostrar la paginación.

---

### Turno 6 — Mili (Reprogramación `PATCH /reservas/:id`)
*(Con sesión **`CLIENTE`**, volvé arriba a **`Vista Cliente`**)*
1. En la columna derecha **Mis viajes**, tocá **`Actualizar`**.
2. En la tarjeta de la **Reserva Principal**, tocá **`Reprogramar`**.
3. En el modal **Reprogramar reserva**:
   - Cambiá **`Tipo de vehículo`** a **`Moto`** (o ajustá **`Nueva fecha y hora`**).
   - Clic en **`Guardar cambios`**.
4. **Qué se ve:** Banner verde **`200`**, la tarjeta pasa a **`Moto`** y recalcula tarifa estimada.
5. *(Opcional en `Consola QA` → bloque 3, pestaña **`PATCH`**)*: clic en **`Probar PATCH {} (400)`** para mostrar cómo Zod bloquea un body vacío.

---

### Turno 7 — Teo (Cancelación tardía M7 `RF-9.7`, UI estilo Uber y concurrencia)
*(Con sesión **`CLIENTE`** en **`Vista Cliente`**)*
1. Para **no cancelar la Reserva Principal**, creá una **Reserva Secundaria** en **Programá un viaje**:
   - Tocá **`Plaza 25 de Mayo`** (origen) y **`Aeropuerto`** (destino).
   - Tocá el acceso rápido de horario **`En 40 min`** *(menos de 60 min → entra en cancelación tardía)*.
   - Clic en **`Confirmar reserva`**.
2. En la nueva tarjeta dentro de **Mis viajes**, clic en **`Cancelar`**.
3. En el modal **Cancelar reserva**:
   - Señalá el cartel amarillo de advertencia: *"Faltan menos de 60 minutos para el viaje: esta cancelación puede generar un cargo financiero en M7."*
   - Tocá el chip de motivo **`Cambió mi horario`** y luego **`Confirmar cancelación`**.
   - La tarjeta pasa a estado **`Cancelada`**.
4. *(Opcional sobre otra reserva de prueba en **`Consola QA`** → bloque 3, pestaña **`Cancelar`**)*: clic en **`2x Cancelar en paralelo`** para mostrar un `200` y un `409` gracias al lock de Redis + `UPDATE` condicional.

---

### Turno 8 — Gus (Activación M5 `OPERADOR`, `Idempotency-Key` y cierre Anti-IDOR `CONDUCTOR 200`)
1. *(Opcional con sesión `CLIENTE`)*: mostrar en **`Consola QA`** → pestaña **`Activar y Webhook M5`** → **`POST /activar (M5 real)`** devuelve **`403`** (RBAC).
2. Abrí **`Conectar sesión`**, cambiá al rol **`OPERADOR`** y aplicá el token.
3. En **`Vista Cliente`** → **Mis viajes**, mostrale al profe cómo automáticamente aparece la barra **`Consultar por cliente (Operador / Servicio)`**: ingresá el UUID del cliente (`11111111-1111-4111-8111-111111111111`) y tocá **`Buscar`**.
4. Sobre la **Reserva Principal**, clic en **`Activar en M5`** desde la tarjeta (o desde **`Consola QA`** → pestaña **`Activar y Webhook M5`** → **`POST /activar (M5 real)`** / **`2x Activar en paralelo`**).
5. **Copiá el `solicitudDespachoId`** que devuelve (ej. `sol-m5-...`), porque lo necesita Sol en el Turno 9.
6. **Cierre del Anti-IDOR de Gianna:** Abrí **`Conectar sesión`**, cambiá al rol **`CONDUCTOR`**, andá a **`Consola QA`** → pegá el ID de la **Reserva Principal** en **`Consultar por ID (UUID)`** → **`GET /:id`** → **ahora sí devuelve `200 OK`**.

---

### Turno 9 — Sol (Webhook M5 `POST /reservas/:id/despacho` e Historial `RF-9.12`)
1. Abrí **`Conectar sesión`**, generá y aplicá un token con rol **`SERVICIO`** o **`solicitud-be (M5)`**.
2. En **`Consola QA`**, bloque **`3. Ciclo de Vida, Concurrencia (RNF-08) y M5`**, pestaña **`Activar y Webhook M5`**:
   - *(Opcional para demostrar la validación nueva de OpenAPI `0.2.0`)*: dejá `solicitud_id` con otro texto (`sol-erronea-999`) y tocá **`POST /despacho (solicitud-be / SERVICIO)`** → responde **`409 CONFLICTO`**.
   - Ahora pegá en **`solicitud_id`** el **`solicitudDespachoId` real** que copió Gus.
   - En **`Webhook M5 resultado`**, dejá **`CONFIRMADA (a ACTIVADA)`** y tocá **`POST /despacho (solicitud-be / SERVICIO)`** → devuelve **`200 OK`** y la reserva pasa a **`ACTIVADA`**.
   - Tocá **`POST /despacho (solicitud-be / SERVICIO)`** una segunda vez → **`200`** idempotente.
3. Pasá a la pestaña **`Historial`** y tocá **`GET /reservas/:id/historial`** (o volvé con sesión **`CLIENTE`** a **`Vista Cliente`** y tocá **`Historial`** en la tarjeta para ver el modal **`Historial del viaje`** con toda la línea de tiempo: creación → modificación → activación).

---

### Turno 10 — Agustín (Scheduler + RabbitMQ `movilidad.eventos` + M8)
1. En **`Consola QA`**, tocá **`GET /health`** y mostrá el pill **`RabbitMQ`** en verde.
2. Explicá cómo cada acción que acaban de clickear Pablo, Mili, Teo, Gus y Sol publicó un evento JSON persistente (`evento_id` UUID, `appId: 'M9'`) al exchange topic **`movilidad.eventos`** en RabbitMQ.
3. Si corrés con Docker, abrí la pestaña **`http://localhost:15672`** (`guest` / `guest` → `Exchanges` → **`movilidad.eventos`**) para mostrar en vivo las métricas de publicación y explicá el ciclo en segundo plano de `ReservationScheduler` (`RF-9.8` recordatorios, `RF-9.9` auto-activación, `RF-9.11` vencimientos).

---

## 4. ¿Cuándo usar `Vista Cliente` vs `Consola QA`?

| Situación en vivo | Vista recomendada | Por qué |
| :--- | :--- | :--- |
| Mostrar UX del pasajero (crear, reprogramar, cancelar tarde, historial) | **`Vista Cliente`** | Flujo limpio estilo app de viajes, chips rápidos y avisos claros (`RNF-15`). |
| Probar idempotencia `200`/`409`, errores `400`/`403`/`422`, headers `DS-04`, `2x` paralelo o webhook M5 | **`Consola QA`** | Expone `claveIdempotencia`, UUID directo, botones paralelos y consola HTTP cruda con headers/ms. |
| Si algún botón de la UI llegara a fallar | Terminal (`curl`) | Usar el **Plan B** de [chuleta_comandos_coloquio.md](./chuleta_comandos_coloquio.md). |
