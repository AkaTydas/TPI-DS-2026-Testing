# Guía Oficial de Coloquio Final — Módulo 9 (Grupo 8)

> **Propósito de este documento:** Que cada uno de los **10 integrantes** pueda preparar y defender en **1 a 2 días** una funcionalidad completa de punta a punta (API → Negocio → Persistencia → Servicios/Infra → Integración), siguiendo exactamente lo que pide la cátedra y aprovechando a **Pablo** y **Gus** como hilos conductores.

---

## 1. Encuadre del Coloquio y Dinámica de Tiempos

Según el documento oficial `Trabajo Práctico Final (Presentación y coloquio).pdf` (con el ajuste real de cursado):

- **Orden de exposición real:** El **Grupo 8** expone **3.º** (porque evalúan **dos profesores en paralelo**, aunque el PDF listaba 5.º de 16). Pasamos **temprano el primer día**: el tribunal va a estar atento y puede pedir abrir el código fuente en vivo.
- **Regla de oro previa:** *"El entorno de ejecución, los servicios y los datos de prueba deberán estar preparados antes de iniciar la presentación."* Apenas arranca la clase (mientras pasan los Grupos 1 y 2), ya tenemos que tener Docker/BD/Redis/RabbitMQ/Frontend levantados, tokens listos y la pestaña de VS Code ordenada.
- **Dos instancias integradas en una misma pasada:**
  1. **Presentación grupal:** explicar alcance + requerimientos funcionales (RF) y demostrar todo ejecutando en vivo (UI / API + integraciones).
  2. **Coloquio individual:** *"Todos los integrantes deberán demostrar y explicar técnicamente, como mínimo, una funcionalidad del módulo, recorriendo el flujo completo de ejecución: API → Negocio → Persistencia → Servicios e infraestructura → Integración."*

### Kit de Estudio del Coloquio (Accesos Rápidos)

Si recién agarrás el proyecto o querés repasar algún concepto antes de estudiar tu turno, tenés todo conectado desde acá:

- [mapa_arquitectura_final.html](./mapa_arquitectura_final.html) — **Mapa visual interactivo** (filtrable por tu Turno 1..10 o por flujo end-to-end).
- [guia_clics_frontend.md](./guia_clics_frontend.md) — **Guía exacta de clics en la interfaz** (`Vista Cliente` + `Consola QA`) para cada uno de los 10 turnos.
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Glosario de conceptos en criollo** + anatomía archivo por archivo de `2026-08-TPI`.
- [chuleta_comandos_coloquio.md](./chuleta_comandos_coloquio.md) — **Comandos Docker, NPM, Plan B en `curl`** e inspección de PostgreSQL, Redis y RabbitMQ.
- [Pruebas/README.md](../Pruebas/README.md) — **Entorno de Integración Real (7 módulos en local):** guía paso a paso (`docker-compose.pruebas.yml`, `Dockerfile.m5`, `seed-integracion.sh`) para levantar **M1 Keycloak + M2 + M4 + M5 + M7 + M8 + M9** y probar flujos 100% reales entre grupos.
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — **Resumen de lo nuevo en TP3** (`DB_SSL`, HSTS, `/config`, PKCE `S256`, M7 `409`/`422`, Playwright E2E).
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — **Detalle de auditoría y hardening de TP2** (locks, anti-IDOR, M2M, scheduler, RabbitMQ).

> **Cómo practicar en tu compu (3 caminos según lo que quieras repasar):**
> - **Modo liviano (sin bajar otros repos, recomendado para ensayar código + clics rápido):** usá `docker compose up -d --build` (o `npx ts-node tests/e2e/e2e-server.ts` sin Docker) desde `2026-08-TPI` siguiendo [chuleta_comandos_coloquio.md](./chuleta_comandos_coloquio.md) y [guia_clics_frontend.md](./guia_clics_frontend.md).
> - **Modo integración real completo (7 módulos reales + Keycloak M1 + Mailpit + Grafana LGTM):** seguí [Pruebas/README.md](../Pruebas/README.md), entrá a `http://localhost:5173/` para loguearte con `cliente1` / `operador1` reales de M1, ver impactos reales en M2, M4, M5, M7, correos en M8 y observabilidad en **Grafana (`http://localhost:3005/`)**.
> - **Despliegue Cloud HTTPS en vivo (Render + Neon PostgreSQL TLS — 15 seg para `RNF-18` y `RNF-12`):** `https://two026-08-tpi-m9-reservas.onrender.com/` (`/health`, `/docs`, headers HSTS; usa exactamente la misma imagen Docker cambiando solo variables de entorno).

### Dos ritmos de presentación

- **Modo Normal (30–40 minutos — objetivo ~35 min):** ~2:30 a 3:00 min por persona + apertura, pases entre bloques y cierre. Permite mostrar código en VS Code + prueba en vivo por cada turno.
- **Modo Turbo (20 minutos — si el profe acorta el reloj):** Cada persona recorta su ficha a **1:30 min**, va directo al archivo del servicio/capa clave y encadena la demo sin pausas largas. En cada ficha figura exactamente **qué recortar en Modo Turbo**.

### Rol de los Hilos Conductores

- **Pablo (`Sanabria Cayre, Ernesto Pablo` — Hilo Conductor 1):** Hace la apertura de 60 segundos presentando el alcance de M9, arranca el **Turno 1** (`POST /reservas`) y conduce los **Turnos 1 al 5** tirando el pase técnico a cada compañero (seguridad, resiliencia, consulta/cache y paginación/observabilidad).
- **Gus (`López, Gustavo Javier` — Hilo Conductor 2):** Toma la posta en el **Bloque 2 (Turnos 6 al 10)** después de que el viaje ya fue creado y consultado, defendiendo el **Turno 8** (Activación hacia M5 + Cloud `DB_SSL`) y coordinando las transiciones finales (reprogramación, cancelación, webhooks/historial y scheduler/RabbitMQ) hasta el cierre conjunto con Pablo.

---

## 2. Tabla Maestra de Distribución (10 Integrantes)

> **Criterio de reparto:** **Gabi**, **Fabri** y **Teo** mantienen las áreas reales donde metieron código/commits (`Keycloak`, `Circuit Breaker`, `RF-9.7 / Frontend + QA`); **Pablo** y **Gus** conducen los dos bloques defendiendo la creación y la activación; los otros 5 turnos (**Gianna/Kiara**, **Avril**, **Mili**, **Sol** y **Agustín**) cubren las piezas restantes con 1 flujo completo cada uno.

| Turno | Integrante (Nombre y apodo) | Rol / Hilo | Funcionalidad asignada (flujo completo) | RF / RNF cubiertos | Normal / Turbo |
| :-: | :--- | :--- | :--- | :---: | :-: |
| **1** | **Pablo** — Sanabria Cayre, Ernesto Pablo | Hilo Conductor 1 + Apertura | Creación de Reserva (`POST /reservas`), Validaciones, Idempotencia (`201`/`200`/`409`) y Orquestación M2/M4/M7 | `RF-9.1`, `RF-9.2`, `RF-9.3`, `RF-9.6`, `DS-04` | 3:00 / 1:45 |
| **2** | **Gabi** — Maciel Sanchez, Gabriel Angel | Tarea real TP2 (`b0f1058`, `98ca291`) | Seguridad Federada Keycloak (M1): JWKS `RS256`, RBAC mínimo privilegio, `client_credentials` M2M, `GET /config`, PKCE `S256` y HSTS | `RNF-06`, `RNF-12`, `RF-1.6` | 3:00 / 1:30 |
| **3** | **Fabri** — Alcaraz, Fabricio Nahuel | Tarea real TP2 (`f27a8d2`, `cae0fb0`) | Resiliencia HTTP (`HttpClient`, Circuit Breaker `opossum`, timeouts `AbortController`, backoff) + Clientes M2/M4/M7 + Caché Redis M7 (TTL 10 min) | `RNF-13`, `RNF-11` | 3:00 / 1:30 |
| **4** | **Gianna ("Kiara")** — Rosin, Gianna Florencia | Bloque 1 | Consulta de Detalle (`GET /reservas/:id`), Caché Redis TTL 60s con invalidación y Protección Anti-IDOR (`CLIENTE` por `sub` y `CONDUCTOR` `403 → 200`) | `RF-9.4`, `RNF-11`, `RNF-06` | 2:30 / 1:30 |
| **5** | **Avril** — Machuca, Avril Micaela | Bloque 1 | Listado Paginado (`GET /reservas` con headers `DS-04`), `X-Request-Id`, `errorHandler` uniforme, Logger JSON, métricas OTel y `GET /health` | `DS-04`, `RNF-03`, `RNF-14`, `RNF-19` | 2:30 / 1:30 |
| **6** | **Mili** — Salas, Milagros Nadir | Bloque 2 | Modificación / Reprogramación (`PATCH /reservas/:id`), reglas de estado, revalidación M2/M4/M7, invalidación caché, auditoría y evento | `RF-9.5`, `RF-9.12` | 2:30 / 1:30 |
| **7** | **Teo** — Lopez, Mateo Jeremias | Tarea real (`d47a094`) + Frontend/QA | Cancelación (`POST /reservas/:id/cancelar`), Cargo Tardío M7 (`409`/`422`), Lock Redis + `UPDATE` condicional, Frontend (`Vista Cliente` / `Consola QA`) y E2E Playwright | `RF-9.7`, `RNF-07`, `RNF-08`, `RNF-15` | 3:30 / 1:45 |
| **8** | **Gus** — López, Gustavo Javier | Hilo Conductor 2 + Commit inicial (`ab5f09b`) | Activación Manual hacia M5 (`POST /reservas/:id/activar`), Lock Redis anti-doble despacho, `Idempotency-Key`, RBAC y Preparación Cloud (`DB_SSL`) | `RF-9.9`, `RNF-08`, `RNF-18`, `RNF-20` | 3:00 / 1:45 |
| **9** | **Sol** — Fernández D'Elia, Sol | Bloque 2 | Webhook Idempotente desde M5 (`POST /reservas/:id/despacho`, `CONFIRMADA → ACTIVADA/VENCIDA`) + Historial Inmutable (`GET /reservas/:id/historial`) | `RF-9.10`, `RF-9.12` | 2:30 / 1:30 |
| **10** | **Agustín** — Benítez, Agustín Nicolas | Bloque 2 + Cierre técnico | Scheduler Automático (`ReservationScheduler`: vencimientos, recordatorios únicos, auto-activación) + RabbitMQ (`movilidad.eventos`) + M8 Notificaciones | `RF-9.8`, `RF-9.9`, `RF-9.11`, `RNF-10`, `RF-8.8` | 3:00 / 1:45 |

---

## 3. Fichas Detalladas de Coloquio (Turnos 1 al 10)

---

### Turno 1 — Pablo (`Sanabria Cayre, Ernesto Pablo`) — Hilo Conductor 1 & Creación de Reserva (`POST /reservas`)

#### 1. Datos clave
- **Rol:** Hilo Conductor del Bloque 1 + Apertura del grupo + Dueño funcional de `POST /reservas`.
- **Requerimientos:** `RF-9.1`, `RF-9.2`, `RF-9.3`, `RF-9.6`, `DS-04`.
- **Tiempo:** **3:00 min** (Normal) / **1:45 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** En `src/routes/reservationRoutes.ts` (L19–L21) entra `POST /reservas`, pasa por `authenticateToken` + `requireRoles(['CLIENTE', 'OPERADOR', 'SERVICIO', 'reservas-be', 'clientes-be'])`. En `src/controllers/reservationController.ts`, `CrearReservaSchema` usa `UbicacionEntradaSchema` (`Direccion` con coordenadas o `string` de dirección según OpenAPI `0.2.0`), valida fecha/vehículo con Zod y `ReservationController.crear` devuelve `201 Created` con header `Location: /reservas/{id}` — o `200` si ya existía por idempotencia.
- **Negocio:** `ReservationService.crearReserva` en `src/services/reservationService.ts` verifica anti-IDOR (`user.sub !== data.clienteId`), consulta idempotencia previa (`coincideUbicacion`), valida ventana de anticipación en `AnticipationValidator.validar` (`30 min – 30 días`, ISO 8601 + IANA), resuelve ubicaciones en texto con `resolverUbicacion` (vía `M4Client.geocodificar` si entró `string`) y verifica origen distinto a destino (`validarOrigenDestinoDistintos`).
- **Persistencia:** `IdempotencyRepository.obtener` (L14) y `guardar` (L38) en `src/repositories/idempotencyRepository.ts` guardan hash/clave en `registro_idempotencia` (`sql/01_init_schema.sql` L83). Si la clave vuelve con distinto payload devuelve `409 Conflict`. Luego `ReservationRepository.crear` (`src/repositories/reservationRepository.ts` L38) inserta en `reservas` (`sql/01_init_schema.sql` L9) y `HistoryRepository.registrar` (`src/repositories/historyRepository.ts` L14) registra en `historial_reservas` (`sql/01_init_schema.sql` L68).
- **Servicios e infraestructura:** Usa un lock distribuido en Redis (`redisClient.acquireLock`, `src/services/reservationService.ts` L173) sobre la `claveIdempotencia` para frenar dos `POST` simultáneos en el mismo milisegundo (`L177` / `L192`).
- **Integración:** Antes de confirmar la reserva en estado `CONFIRMADA`, consulta de forma síncrona a **M2** (`estadoCuenta.estado === 'BLOQUEADO'` L132), **M4** (`origen_valido && destino_valido` L151) y **M7** (cotización estimada). Al cerrar, notifica evento `reserva.creada` / `reserva.confirmada` vía **M8** / RabbitMQ.

#### 3. Qué abrir en VS Code (en orden)
1. `src/routes/reservationRoutes.ts` (L19–L25)
2. `src/controllers/reservationController.ts` (L37–L90)
3. `src/services/anticipationValidator.ts` (L5–L50)
4. `src/services/reservationService.ts` (L73–L200)
5. `src/repositories/idempotencyRepository.ts` (L14–L60)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Vista Cliente** (`#viewClient`), seleccionar chips de origen/destino, vehículo `AUTO`, horario `+60m` y crear la reserva → mostrar el banner verde `201 Created` y el ID asignado.
- En **Consola QA** (`#viewTech`), apretar `#btnReuseIdemp` y reenviar con mismo payload (`200 OK`, mismo ID) vs cambiar dirección con la misma clave (`409 Conflict`).

#### 5. Guion de exposición + Frase de pase
> *"Somos el Grupo 8 y desarrollamos el Módulo 9: Reservas Programadas de Viajes. El módulo gestiona el ciclo completo de reservas con anticipación — desde la creación y cotización hasta su activación automática a despacho o cancelación — persistiendo en PostgreSQL propio, cacheando y bloqueando concurrencia en Redis, publicando eventos en RabbitMQ y validando identidades con Keycloak.*
> *Arranco por el flujo de creación (`POST /reservas`). La petición entra por `reservationRoutes.ts`, valida el contrato con Zod en `CrearReservaSchema` y exige `CLIENTE` o roles privilegiados. En `ReservationService.crearReserva` chequeamos que un `CLIENTE` no cree viajes para otro `sub`, validamos la ventana de 30 minutos a 30 días en `AnticipationValidator.validar`, y consultamos en secuencia a M2 (cuenta activa), M4 (cobertura de origen/destino) y M7 (tarifa estimada). Para que no haya duplicados bajo reintentos o doble click, combinamos `IdempotencyRepository` sobre la tabla `registro_idempotencia` con un lock en Redis (`acquireLock`). Si todo cierra, `ReservationRepository.crear` guarda en PostgreSQL y `ReservationController.crear` responde `201` con el header `Location`."*
- **En Modo Turbo (1:45):** Mostrar solo `reservationService.ts` (L73–L177) y crear la reserva en la UI sin hacer el test manual de `409`.
- **Frase de pase a Gabi:** *"Para llegar a esa línea 80 donde verificamos el `user.sub`, primero el middleware ya tuvo que validar el JWT real emitido por Keycloak. Esa parte de identidad, roles y PKCE la implementó Gabi, así que le paso la palabra."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Qué pasa si dos clientes mandan exactamente la misma `claveIdempotencia` al mismo tiempo?**
   - *Respuesta:* El segundo choca contra `redisClient.acquireLock` en `reservationService.ts` (L173); al liberarse o reintentar lee `registro_idempotencia` (`200` si payload igual, `409` si payload distinto).
2. **¿Por qué validan `AnticipationValidator` con zona horaria IANA además de UTC?**
   - *Respuesta:* Porque la fecha ingresa en ISO 8601 con offset y guardamos también la zona IANA verificada con `Intl.DateTimeFormat` (`anticipationValidator.ts` L18) para interpretar correctamente fechas locales del pasajero.
3. **¿La reserva nace `PENDIENTE` o `CONFIRMADA`?**
   - *Respuesta:* Si M2 aprueba la cuenta, M4 aprueba cobertura y M7 devuelve cotización sin caída, nace confirmada inmediatamente (`CONFIRMADA`); además queda registrada en `historial_reservas`.

#### 7. Material de profundización (Explicaciones y Glosario)
- [explicacion_commits_alineacion_g9.md](../Explicaciones/TPI-Principal/explicacion_commits_alineacion_g9.md) — Contrato unificado de `POST /reservas` (`RespuestaCreacion`), validaciones e idempotencia compartida con G9.
- [explicacion_integracion_real_y_frontend.md](../Explicaciones/TPI-Principal/explicacion_integracion_real_y_frontend.md) — Cómo M9 se adapta a los contratos reales de M2, M4 y M7 al crear una reserva.
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Hardening de validaciones (origen ≠ destino, UUID, locks de creación).
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — Conceptos de **Bloque A** (REST/Zod/Status), **Bloque D** (PostgreSQL/SQL parametrizado) y **Bloque G** (Idempotencia).
- [chuleta_comandos_coloquio.md](./chuleta_comandos_coloquio.md) — **Bloque 2 `curl`** para demostrar `201`, `200` idempotente y `409` en terminal.
- [Pruebas/README.md](../Pruebas/README.md) — Cómo levantar y probar `POST /reservas` contra **M2 + M4 + M7 + M8 reales** (incluye cliente bloqueado `cliente3` → `422` y geocodificación real en M4).

---

### Turno 2 — Gabi (`Maciel Sanchez, Gabriel Angel`) — Seguridad Keycloak (M1), RBAC, M2M, `GET /config` y PKCE

#### 1. Datos clave
- **Rol:** Tarea real de TP2 (`b0f1058`, `98ca291`) integrada con PKCE y Cloud Hardening de TP3.
- **Requerimientos:** `RNF-06`, `RNF-12`, `RF-1.6`.
- **Tiempo:** **3:00 min** (Normal) / **1:30 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** Todos los endpoints de `/reservas` pasan por `authenticateToken` y `requireRoles(...)` definidos en `src/middlewares/auth.ts`. Además, en `src/routes/healthRoutes.ts` (L7) se expone `GET /config` público (`publicConfig` en `src/controllers/healthController.ts` L39) para entregar la configuración OIDC al navegador sin exponer secretos. En `src/app.ts` (L12 y L25) se configura `trust proxy` y el header `Strict-Transport-Security` (HSTS) cuando el request llega vía HTTPS/proxy.
- **Negocio:** En `src/middlewares/auth.ts`, `authenticateToken` (L60) valida firma asimétrica **RS256** buscando el `kid` (L91) en el endpoint JWKS de Keycloak (`jwksClient` L9), verifica `iss`/expiración y normaliza los roles con `extractAndNormalizeRoles` (L25) soportando `decoded.roles` (L30), `realm_access.roles` (L42) y `resource_access[client].roles` (L51). Luego `requireRoles` (L192) aplica mínimo privilegio usando `SERVICE_ROLES` (L139), `isServiceRole` (L156), `isServiceUser` (L169) e `isAuthorizedPrivilegedUser` (L179).
- **Persistencia:** Aunque el middleware no consulta SQL directamente, inyecta `req.user` (`sub` + `roles`), que luego todas las capas de servicio/repositorio usan para filtrar propiedad del recurso en PostgreSQL (ej. `cliente_id = sub`).
- **Servicios e infraestructura:** Para llamadas salientes hacia otros módulos del consorcio, `src/clients/serviceToken.ts` (`getServiceToken` L41 y `clearServiceTokenCache` L14) obtiene y cachea en memoria un token Machine-to-Machine con el flujo OAuth2 `client_credentials` contra Keycloak.
- **Integración:** Doble integración con **M1 (Keycloak)**: backend ↔ M1 por JWKS RS256 + `client_credentials`, y navegador ↔ M1 en `public/app.js` mediante **Authorization Code + PKCE (`S256`)** usando `loadPublicOidcConfig`, `startKeycloakPkceLogin` y `handleKeycloakCallbackIfPresent` a partir de lo que responde `GET /config`.

#### 3. Qué abrir en VS Code (en orden)
1. `src/middlewares/auth.ts` (L9–L95 y L139–L225)
2. `src/clients/serviceToken.ts` (L14–L96)
3. `src/controllers/healthController.ts` (L39–L48) + `src/app.ts` (L12–L28)
4. `public/app.js` (sección `loadPublicOidcConfig` / `startKeycloakPkceLogin`)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- Abrir `GET /config` en el navegador (o desde Consola QA) para mostrar cómo el frontend lee dinámicamente `keycloakUrl`, `keycloakRealm` y `keycloakFrontClientId`.
- Abrir el modal **Sesión / Auth** (`#modalSession`) y mostrar el botón `#btnKeycloakLogin` (PKCE S256) y cómo al pegar o pedir un JWT de `CLIENTE` se decodifica `sub` y `roles`.

#### 5. Guion de exposición + Frase de pase
> *"Me encargué de la integración de seguridad con Keycloak (M1). En `src/middlewares/auth.ts`, `authenticateToken` extrae el `Bearer` token, lee el `kid` del header y descarga la clave pública por JWKS con `jwks-rsa` para validar firma asimétrica `RS256` sin secretos locales hardcodeados. Como distintos tokens de Keycloak traen los roles en lugares diferentes, `extractAndNormalizeRoles` unifica `roles`, `realm_access.roles` y `resource_access`. Después `requireRoles` aplica mínimo privilegio diferenciando roles humanos (`CLIENTE`, `CONDUCTOR`, `OPERADOR`) y service accounts (`reservas-be`, `clientes-be`, `solicitud-be`).*
> *Cuando M9 tiene que hablar hacia afuera (M2, M4, M5, M7, M8), `getServiceToken` en `src/clients/serviceToken.ts` pide y cachea un JWT por OAuth2 `client_credentials`. Y para el frontend en el TP3 agregamos `GET /config` y flujo OIDC Authorization Code con PKCE `S256`, además de `trust proxy` y HSTS en `src/app.ts`."*
- **En Modo Turbo (1:30):** Mostrar solo `src/middlewares/auth.ts` (L25–L95 y L192) + `serviceToken.ts` (L41).
- **Frase de pase a Fabri (dicha por Pablo):** *"Ahora bien, ya tenemos el token M2M listo para llamar a los demás módulos; pero ¿qué pasa si M2, M4 o M7 se cuelgan o responden lento? Ahí entra el Circuit Breaker y la resiliencia HTTP que armó Fabri."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Por qué usan `RS256` + JWKS en vez de un secreto `HS256` compartido?**
   - *Respuesta:* Con `RS256`, solo Keycloak (M1) tiene la clave privada para firmar; M9 únicamente verifica con la clave pública obtenida del endpoint JWKS, eliminando secretos compartidos entre servicios.
2. **¿Por qué en el frontend se usa PKCE (`S256`) y no `client_credentials`?**
   - *Respuesta:* Porque el navegador es un cliente público y no puede guardar un `client_secret` seguro; PKCE protege el código de autorización mediante un `code_verifier` / `code_challenge` SHA-256 generado en Web Crypto.
3. **¿Un service account cualquiera (`clientes-be`) puede activar una reserva o recibir webhook?**
   - *Respuesta:* No, `reservationRoutes.ts` (L71 y L78) aplica mínimo privilegio: activar permite `solicitud-be`/`OPERADOR` y el webhook `/despacho` excluye a `clientes-be`.

#### 7. Material de profundización (Explicaciones y Glosario)
- [Tarea_Keycloack.md](../Explicaciones/TPI-Principal/Tarea_Keycloack.md) — Explicación paso a paso de la integración con Keycloak JWKS `RS256` y resolución de roles.
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Blindaje RBAC de mínimo privilegio (`*-be`) y tokens M2M `client_credentials` (`serviceToken.ts`).
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — Endpoint público `GET /config`, login web OIDC Authorization Code + PKCE (`S256`) y `trust proxy`/HSTS.
- [tarea_1.md](../Explicaciones/TPI-Principal/tarea_1.md) — Buenas prácticas de higiene de repositorio y gestión de secretos (`RNF-06`).
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque C** completo (JWT, `RS256` vs `HS256`, JWKS, RBAC, M2M, PKCE `S256` y HSTS).
- [Pruebas/README.md](../Pruebas/README.md) — Cómo probar login PKCE real (`m9-front` en `http://localhost:5173/`) y M2M `grupo-08` contra **Keycloak M1 real (`2026-TPI-M1`)**.

---

### Turno 3 — Fabri (`Alcaraz, Fabricio Nahuel`) — Resiliencia HTTP (`HttpClient` + Circuit Breaker) + Clientes M2/M4/M7 y Caché Redis M7

#### 1. Datos clave
- **Rol:** Tarea real de TP2 (`f27a8d2`, `cae0fb0`) conectando M2, M4 y M7 con caché Redis de cotizaciones.
- **Requerimientos:** `RNF-13`, `RNF-11`.
- **Tiempo:** **3:00 min** (Normal) / **1:30 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** Cuando un cliente llama a `POST /reservas` o `PATCH /reservas/:id`, las fallas de red o circuitos abiertos contra servicios externos se traducen en respuestas controladas (`503 Service Unavailable` si un módulo obligatorio cae, o preservando errores `4xx` si son de negocio del módulo externo).
- **Negocio:** `HttpClient` en `src/clients/httpClient.ts` (`request` L31 y `executeRequest` L89) centraliza las llamadas HTTP salientes con **Circuit Breaker (`opossum`)** por servicio, **timeouts estrictos con `AbortController`** (L153) y **reintentos con backoff exponencial** ante fallas transitorias (5xx / red), sin reintentar errores `4xx` del cliente.
- **Persistencia:** No toca PostgreSQL directo, pero evita que respuestas corruptas o caídas de externos dejen reservas a medio escribir porque valida todo antes del `INSERT`/`UPDATE`. Además cachea tarifas en Redis para reducir viajes externos repetidos.
- **Servicios e infraestructura:**
  - En `src/clients/m7Client.ts`, `M7Client.estimarTarifa` (L78) consulta primero **Redis** (`L85`, `redisClient.get` / `set` con **TTL de 10 minutos**) antes de invocar a M7, disminuyendo latencia y carga sobre Tarifas.
  - En `src/config/redis.ts`, `RedisManager.get` (L66) y `set` (L84) manejan fallos de forma segura sin tirar abajo la app.
- **Integración:** Orquesta los adaptadores reales hacia el consorcio:
  - **M2 (`src/clients/m2Client.ts`):** `M2Client.verificarEstadoCuenta` → `GET /api/v1/clientes/:id/estado-cuenta` (`ACTIVO`/`BLOQUEADO`; `404`/`400` → `422 CLIENTE_INEXISTENTE`; `401`/`403` → `503`).
  - **M4 (`src/clients/m4Client.ts`):** `M4Client.geocodificar` (`POST /api/v1/geocodificaciones` cuando llega texto; `coincidencias: []` → `422 FUERA_DE_COBERTURA`) y `M4Client.validarYEstimar` (`GET /api/v1/rutas/estimacion` → `distancia_estimada_km` y `eta_minutos`; errores `[400, 422, 429]` → `SOLICITUD_RECHAZADA_POR_M4`).
  - **M7 (`src/clients/m7Client.ts`):** `M7Client.estimarTarifa` → `POST /api/v1/tarifas/estimaciones` (cotización con `tipo_vehiculo`).

#### 3. Qué abrir en VS Code (en orden)
1. `src/clients/httpClient.ts` (L31–L160)
2. `src/clients/m2Client.ts` (L13–L35)
3. `src/clients/m4Client.ts` (L35–L75)
4. `src/clients/m7Client.ts` (L78–L125)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Consola QA**, mostrar cómo se ve la tarifa estimada devuelta en un `POST /reservas` y, si se repite una reserva con igual origen/destino/vehículo dentro de los 10 minutos, explicar que sale directo de Redis sin volver a pegarle a M7 (se ve en la diferencia de ms en la consola HTTP).
- Mostrar también un caso `422`/`400` con coordenadas fuera de cobertura (`#btnPresetOutOfBounds`) para ver validación de M4.

#### 5. Guion de exposición + Frase de pase
> *"Yo implementé la capa de resiliencia en `src/clients/httpClient.ts` para proteger a M9 cuando llama a los otros microservicios. Todas las salidas pasan por `HttpClient.request` y `executeRequest`: ahí envolvemos cada cliente en un Circuit Breaker con `opossum`, aplicamos timeout usando `AbortController` para no dejar requests colgados y hacemos backoff exponencial ante fallas transitorias de red o `5xx`, preservando los `4xx` porque un error de validación no se arregla reintentando.*
> *Sobre ese `HttpClient` corren `M2Client` para validar que el cliente esté `ACTIVO`, `M4Client` para validar cobertura y calcular ruta, y `M7Client.estimarTarifa`, donde además guardamos la cotización en Redis con TTL de 10 minutos para evitar recalcular lo mismo una y otra vez."*
- **En Modo Turbo (1:30):** Abrir solo `httpClient.ts` (L31 y `AbortController` L153) + `m7Client.ts` (caché L85).
- **Frase de pase a Gianna/Kiara (dicha por Pablo):** *"Vimos caché de tarifas en M7; ahora veamos qué pasa cuando alguien consulta una reserva puntual por ID (`GET /reservas/:id`), cómo la cacheamos en Redis y cómo evitamos que un usuario o conductor vea viajes que no le corresponden. Va Gianna."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Qué diferencia hay entre el estado Abierto y Semi-abierto de un Circuit Breaker?**
   - *Respuesta:* En Abierto falla rápido (`503`) sin saturar al microservicio caído; pasado el cooldown entra en Semi-abierto dejando pasar una petición de prueba para decidir si vuelve a Cerrado.
2. **¿Por qué no reintentan cuando M2 o M4 devuelven `400` o `404`?**
   - *Respuesta:* Porque los `4xx` son errores determinísticos (cliente inexistente, dirección inválida), no fallas transitorias; reintentarlos solo agregaría latencia. (Verificado en `m4Client.ts` L69 / `m7Client.ts` L120).
3. **¿Cómo evitan acoplar M9 si otro grupo cambia una URL?**
   - *Respuesta:* Cada cliente (`M2Client`, `M4Client`, `M7Client`) encapsula su ruta y adapta su payload/DTO desde variables de entorno (`M2_CLIENTES_URL`, etc.), sin ensuciar `ReservationService`.

#### 7. Material de profundización (Explicaciones y Glosario)
- [informe_resiliencia_circuit_breaker-Fabricio.md](../Explicaciones/TPI-Principal/informe_resiliencia_circuit_breaker-Fabricio.md) — Diseño de Circuit Breaker con `opossum`, umbrales de fallo, timeouts y backoff exponencial.
- [tarea_3.md](../Explicaciones/TPI-Principal/tarea_3.md) — Por qué se eliminaron fallbacks silenciosos hacia respuestas `503` controladas cuando cae una dependencia obligatoria.
- [explicacion_integracion_real_y_frontend.md](../Explicaciones/TPI-Principal/explicacion_integracion_real_y_frontend.md) — Adaptación de clientes M2, M4 y M7 a los endpoints reales del consorcio.
- [Observaciones-Fabricio.md](../Explicaciones/TPI-Principal/Observaciones-Fabricio.md) — Notas técnicas y criterios de revisión de la arquitectura HTTP.
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque E** (Caché Redis TTL 10 min en M7) y **Bloque G** (Circuit Breaker `opossum`, `AbortController`, backoff).

---

### Turno 4 — Gianna ("Kiara") (`Rosin, Gianna Florencia`) — Consulta por ID (`GET /reservas/:id`), Caché Redis TTL 60s y Anti-IDOR

#### 1. Datos clave
- **Rol:** Bloque 1 — Lectura segura, caché de detalle e `IDOR` de pasajero y conductor.
- **Requerimientos:** `RF-9.4`, `RNF-11`, `RNF-06`.
- **Tiempo:** **2:30 min** (Normal) / **1:30 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** `GET /reservas/:id` en `src/routes/reservationRoutes.ts` (L33–L46) admite `CLIENTE`, `CONDUCTOR`, `OPERADOR`, `SERVICIO` y service accounts `*-be`. En `src/controllers/reservationController.ts`, `obtenerPorId` (L179) ejecuta `assertValidUuid(id)` (L11, `UUID_REGEX` L6) antes de ir al servicio, devolviendo `400` si el ID no es un UUID válido.
- **Negocio:** `ReservationService.obtenerPorId` en `src/services/reservationService.ts` (L287) aplica **control anti-IDOR** en línea L322:
  - Si es rol privilegiado (`OPERADOR`/`SERVICIO`/`*-be`) o `user.sub === reserva.clienteId`, puede leer siempre.
  - Si el token es de **`CONDUCTOR`**, **solo puede leer la reserva si ya fue activada/despachada** (`estado === 'ACTIVADA'` o tiene `solicitudDespachoId`); caso contrario lanza `403 Forbidden` (regla `403 → 200` tras activación en M5).
- **Persistencia:** Si no hay hit de caché, llama a `ReservationRepository.obtenerPorId` (`src/repositories/reservationRepository.ts` L132) que ejecuta `SELECT` parametrizado en la tabla `reservas` (`sql/01_init_schema.sql` L9).
- **Servicios e infraestructura:** Cache-Aside con **Redis** (`src/services/reservationService.ts` L293 y `L302`): primero busca `redisClient.get(cacheKey)`; si no está, lee PostgreSQL y guarda en Redis con **TTL de 60 segundos** (`redisClient.set` en `src/config/redis.ts` L84). Cada escritura (`modificarReserva`, `cancelarReserva`, `activarReserva`, `webhookDespacho`) invalida esa clave con `redisClient.del` (L103) para no servir datos viejos.
- **Integración:** El token de entrada viene firmado por **M1 (Keycloak)** (que aporta `sub` y roles), y el estado que habilita al `CONDUCTOR` proviene del ciclo de despacho conectado con **M5**.

#### 3. Qué abrir en VS Code (en orden)
1. `src/routes/reservationRoutes.ts` (L33–L46)
2. `src/controllers/reservationController.ts` (L11–L20 y L179–L190)
3. `src/services/reservationService.ts` (L287–L339)
4. `src/repositories/reservationRepository.ts` (L132–L145)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Consola QA**, copiar el ID de la reserva creada por Pablo y hacer clic en `#btnGetById` con el JWT de `CLIENTE` (muestra `200`, y en el segundo clic baja la latencia por Redis).
- Cambiar en `#modalSession` a un token de **`CONDUCTOR`** y consultar la misma reserva aún `CONFIRMADA` → muestra **`403 Forbidden`** (anti-IDOR). *(Dejar la reserva lista para cuando Gus la active y vuelva a dar `200`).*

#### 5. Guion de exposición + Frase de pase
> *"A mí me toca el flujo de consulta por ID (`GET /reservas/:id`). Primero en `reservationRoutes.ts` habilitamos `CLIENTE`, `CONDUCTOR` y roles administrativos, y en `ReservationController.obtenerPorId` validamos que el parámetro sea un UUID bien formado con `assertValidUuid`.*
> *Ya en `ReservationService.obtenerPorId`, implementamos el patrón Cache-Aside con Redis: consultamos primero por clave con `redisClient.get`; si hay miss, `ReservationRepository.obtenerPorId` consulta PostgreSQL por consulta parametrizada y guardamos el resultado en Redis con TTL de 60 segundos (que se invalida con `redisClient.del` cada vez que cambia la reserva).*
> *Sobre el objeto obtenido aplicamos la regla anti-IDOR: un `CLIENTE` solo ve reservas cuyo `clienteId` coincida con su `sub` del JWT, y un `CONDUCTOR` recibe `403` mientras la reserva no esté activada en despacho (`ACTIVADA` o con `solicitudDespachoId`), evitando que espíe viajes programados antes de tiempo."*
- **En Modo Turbo (1:30):** Mostrar solo `reservationService.ts` (L287–L339) + prueba del `403` con `CONDUCTOR`.
- **Frase de pase a Avril (dicha por Pablo):** *"Así consultamos una reserva individual; ahora cuando queremos listar varias reservas paginadas, manejar errores uniformes o saber si la DB, Redis y RabbitMQ están vivos, entra el bloque de estándares REST y observabilidad que explica Avril."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Por qué validan el anti-IDOR después de sacar la reserva de caché y no antes?**
   - *Respuesta:* Porque la caché almacena la reserva completa por su `id`, y con ese DTO en memoria evaluamos `user.sub === reserva.clienteId` o los roles del usuario sin golpear la BD en cada lectura.
2. **¿Qué pasa si un cliente modifica la reserva y otro hace `GET /reservas/:id` a los 2 segundos?**
   - *Respuesta:* No lee datos viejos porque las operaciones de escritura llaman a `redisClient.del` para invalidar la clave de caché inmediatamente.
3. **¿Por qué un `CONDUCTOR` sí puede ver la reserva una vez activada?**
   - *Respuesta:* Porque en ese momento M9 ya generó la solicitud en M5 (`solicitudDespachoId`) o pasó a `ACTIVADA`, y el chofer necesita los datos de origen/destino para tomar el viaje.

#### 7. Material de profundización (Explicaciones y Glosario)
- [tarea_4_permiso_conductor.md](../Explicaciones/TPI-Principal/tarea_4_permiso_conductor.md) — Explicación específica de la regla `CONDUCTOR` en `GET /reservas/:id` (`403` antes de activar → `200` después).
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Controles Anti-IDOR por `sub`, validación estricta de UUID y caché Redis con invalidación.
- [guia_pruebas_manuales_tp2.md](../Explicaciones/TPI-Principal/guia_pruebas_manuales_tp2.md) — Secuencia práctica paso a paso para demostrar el paso `403 → 200` del rol `CONDUCTOR`.
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque C** (Anti-IDOR) y **Bloque E** (Cache-Aside Redis TTL 60s + `del()`).

---

### Turno 5 — Avril (`Machuca, Avril Micaela`) — Listado Paginado (`GET /reservas`), Estándares REST, Error Handler, OTel y `GET /health`

#### 1. Datos clave
- **Rol:** Bloque 1 — Estándares de API (`DS-04`), observabilidad y salud profunda de infraestructura.
- **Requerimientos:** `DS-04`, `RNF-03`, `RNF-14`, `RNF-19`.
- **Tiempo:** **2:30 min** (Normal) / **1:30 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:**
  - `GET /reservas` en `src/routes/reservationRoutes.ts` (L26–L32) → `ReservationController.listar` (`src/controllers/reservationController.ts` L111–L177), valida `page` y `size` (L129–L161) y devuelve headers estándar `DS-04`: `X-Total-Count`, `X-Page`, `X-Page-Size` y `X-Total-Pages`.
  - `GET /health` en `src/routes/healthRoutes.ts` (L6) → `healthCheck` (`src/controllers/healthController.ts` L7).
  - Errores centralizados en `src/middlewares/errorHandler.ts` (`errorHandler` L6: captura `ZodError` L14, `SyntaxError` JSON L25 y `AppError` L35 devolviendo formato unificado `{ codigo, mensaje, detalle }`).
- **Negocio:** `ReservationService.listarPorCliente` (`src/services/reservationService.ts` L271) valida que si no es admin/servicio, `user.sub === clienteId` (L273) antes de consultar.
- **Persistencia:** `ReservationRepository.listarPorCliente` (`src/repositories/reservationRepository.ts` L164) consulta las reservas filtradas por `cliente_id` ordenadas desde PostgreSQL (`idx_reservas_cliente_id`, `sql/01_init_schema.sql` L61).
- **Servicios e infraestructura:**
  - Correlación de trazas: `requestIdMiddleware` (`src/middlewares/requestId.ts` L7) asigna o propaga `X-Request-Id` y lo inyecta en el span activo de OpenTelemetry (`activeSpan` L15).
  - Logging estructurado: `logger` (`src/config/logger.ts` L35) emite logs JSON correlacionables con niveles controlados en `test`.
  - Métricas OpenTelemetry en `src/telemetry/metrics.ts`: `reservasCreadasCounter` (L6), `reservasActivacionesCounter` (L11), `reservasActivacionDuracionHistogram` (L15), `reservasCancelacionesCounter` (L21) y `reservasModificacionesCounter` (L25).
  - `healthCheck` (`src/controllers/healthController.ts` L7) verifica PostgreSQL, Redis y llama a `rabbitClient.ensureConnected()` (`src/config/rabbitmq.ts` L16) para reconectar RabbitMQ automáticamente si se había caído.
- **Integración:** El `X-Request-Id` se propaga hacia los módulos externos vía `HttpClient`, permitiendo seguir una petición de punta a punta entre microservicios y hacia Grafana/Loki/Prometheus de 5.º año.

#### 3. Qué abrir en VS Code (en orden)
1. `src/controllers/reservationController.ts` (L111–L177)
2. `src/middlewares/requestId.ts` (L7–L21) + `src/middlewares/errorHandler.ts` (L6–L45)
3. `src/controllers/healthController.ts` (L7–L38)
4. `src/telemetry/metrics.ts` (L6–L30)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Consola QA**, pulsar `#btnHealth` y mostrar los estados `PostgreSQL`, `Redis`, `RabbitMQ` más el `x-request-id` generado en el banner/consola HTTP.
- Ejecutar `#btnList` (`page=1&size=5`) y señalar los headers `x-total-count`, `x-page`, `x-page-size`, `x-total-pages` en la consola `#httpConsole`.
- En **Grafana (`http://localhost:3005/d/m9-reservas-observabilidad`, `admin`/`admin`)**, mostrar el dashboard con métricas OTel en vivo, buscar en **Explore → Tempo** la traza distribuida con `{ span.http.request_id = "..." }` y consultar en **Explore → Loki** los logs JSON de los 6 módulos reales.

#### 5. Guion de exposición + Frase de pase
> *"Cierro este primer bloque mostrando listado paginado, manejo uniforme de errores y observabilidad. En `ReservationController.listar` validamos `page` y `size` y devolvemos los headers estándar de paginación (`X-Total-Count`, `X-Page`, `X-Page-Size`, `X-Total-Pages`), mientras `ReservationService.listarPorCliente` impide listar viajes ajenos salvo roles autorizados.*
> *Transversalmente, cada petición entra por `requestIdMiddleware`, que propaga `X-Request-Id` al header de respuesta y al span de OpenTelemetry (`src/telemetry/metrics.ts` + `logger.ts`), y si algo falla lo ataja `errorHandler` devolviendo siempre `{ codigo, mensaje, detalle }`. Por último, `GET /health` revisa PostgreSQL, Redis y ejecuta `rabbitClient.ensureConnected()` para auto-reconectar RabbitMQ si el broker levantó tarde."*
- **En Modo Turbo (1:30):** Mostrar solo `reservationController.ts` (L111) + `healthController.ts` (L7) y pulsar `#btnHealth`.
- **Pase de posta de Pablo a Gus:** *"Con esto cerramos creación, seguridad, resiliencia, lectura y observabilidad. Ahora le paso la posta a Gus para que coordine todo el ciclo de cambios, cancelaciones, despacho y automatización."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Por qué devuelven un array en `GET /reservas` y la metadata de paginación en headers HTTP (`X-Total-Count`, etc.)?**
   - *Respuesta:* Es el estándar `DS-04` definido en el contrato unificado OpenAPI del consorcio para mantener compatibilidad directa entre M9 Grupo 8 y Grupo 9.
2. **¿Cómo evitan que una caída transitoria de RabbitMQ deje el `/health` roto para siempre?**
   - *Respuesta:* `healthCheck` invoca `rabbitClient.ensureConnected()` (`src/config/rabbitmq.ts` L16), que reintenta conectarse respetando un cooldown de 3000 ms para no saturar el broker.
3. **¿Cómo distinguen un error de validación de esquema de un error de negocio en `errorHandler.ts`?**
   - *Respuesta:* `errorHandler` verifica `instanceof ZodError` (L14 → `400`), `instanceof SyntaxError` para JSON mal formado (L25 → `400`) y `instanceof AppError` (L35 → status de negocio como `403`/`404`/`409`/`422`).

#### 7. Material de profundización (Explicaciones y Glosario)
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Implementación del logger estructurado JSON (`logger.ts`) y correlación de trazas.
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — Reconexión automática de RabbitMQ (`ensureConnected`) invocada desde `GET /health`.
- [explicacion_commits_alineacion_g9.md](../Explicaciones/TPI-Principal/explicacion_commits_alineacion_g9.md) — Estándares REST (`DS-04`), paginación y formato unificado de errores en español (`{ codigo, mensaje, detalle }`).
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque A** (Headers `DS-04`, `X-Request-Id`) y **Bloque H** (OpenTelemetry, métricas de negocio y `/health`).

---

### Turno 6 — Mili (`Salas, Milagros Nadir`) — Reprogramación / Modificación (`PATCH /reservas/:id`)

#### 1. Datos clave
- **Rol:** Bloque 2 — Modificación segura de viajes programados y trazabilidad de cambios.
- **Requerimientos:** `RF-9.5`, `RF-9.12`.
- **Tiempo:** **2:30 min** (Normal) / **1:30 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** `PATCH /reservas/:id` en `src/routes/reservationRoutes.ts` (L48–L54) con roles `['CLIENTE', 'OPERADOR', 'SERVICIO', 'reservas-be', 'clientes-be']`. En `src/controllers/reservationController.ts`, `ModificarReservaSchema` (L49) exige al menos un campo modificable y `modificar` (L191) valida el UUID (`L194`) antes de pasar al servicio.
- **Negocio:** `ReservationService.modificarReserva` en `src/services/reservationService.ts` (L341) valida:
  1. Que la reserva exista (`L361`) y pertenezca al usuario o sea admin (`L370`).
  2. Estado editable (`PENDIENTE` o `CONFIRMADA`, L379) y **que no haya sido enviada a despacho todavía** (`!reserva.solicitudDespachoId`, L388).
  3. Que el viaje actual siga dentro de la ventana permitida (`minutosHastaViajeActual < config.anticipation.minMinutes`, L400).
  4. Si cambia `zonaHoraria` o `fechaHora`, revalida con `AnticipationValidator.validar`; si `origen` o `destino` llegan como texto, resuelve coordenadas con `resolverUbicacion` (`M4Client.geocodificar`) y verifica `validarOrigenDestinoDistintos`.
  5. Si cambia origen, destino o tipo de vehículo (`L439`), recalcula tarifa/ruta.
- **Persistencia:** Usa `ReservationRepository.actualizarCondicional` (`src/repositories/reservationRepository.ts` L226) en lugar de un `UPDATE` ciego, asegurando en SQL que el estado siga siendo válido al momento de escribir (`L511` en `reservationService.ts`). Además registra en `historial_reservas` (`HistoryRepository.registrar`) **exactamente qué cambió** (`valorAnterior` / `valorNuevo` + `actorRol`).
- **Servicios e infraestructura:**
  - Toma un lock distribuido en Redis (`acquireLock` L349) por `id` de reserva para evitar que alguien cancele o active mientras se modifica.
  - Al terminar, invalida la caché de `GET /reservas/:id` con `redisClient.del` e incrementa el contador OTel `reservasModificacionesCounter`.
- **Integración:** Re-consulta **M2** (`L430`, cuenta no bloqueada), **M4** (`L456`, nueva cobertura/ruta si cambió recorrido) y **M7** (nueva tarifa estimada si cambió ruta o vehículo), y finalmente publica evento `reserva.modificada` hacia **M8 / RabbitMQ**.

#### 3. Qué abrir en VS Code (en orden)
1. `src/controllers/reservationController.ts` (L49–L61 y L191–L209)
2. `src/services/reservationService.ts` (L341–L525)
3. `src/repositories/reservationRepository.ts` (L226–L285)
4. `src/repositories/historyRepository.ts` (L14–L57)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Vista Cliente**, abrir **Reprogramar** (`#modalReschedule`) en la tarjeta de la reserva recién creada, cambiar el vehículo a `MOTO` (o correr la hora) y guardar → mostrar que actualiza el viaje y la tarifa estimada.
- *(Opcional en Consola QA)*: tocar `#btnPatchEmpty` para demostrar cómo Zod (`ModificarReservaSchema`) frena un `PATCH {}` vacío con `400`.

#### 5. Guion de exposición + Frase de pase
> *(Gus introduce el Bloque 2 y pasa a Mili):*
> *"Una vez confirmada la reserva, el usuario puede necesitar cambiar horario, vehículo o destino: eso va por `PATCH /reservas/:id`. En `ReservationController.modificar` validamos UUID y usamos el schema `ModificarReservaSchema` de Zod para rechazar cuerpos vacíos.*
> *En `ReservationService.modificarReserva`, primero tomamos un lock en Redis sobre esa reserva para evitar carreras, comprobamos propiedad (`sub`), y exigimos que esté en estado `CONFIRMADA`/`PENDIENTE` y todavía sin `solicitudDespachoId`. Si cambia fecha revalidamos anticipación con `AnticipationValidator`, y si cambian recorrido o vehículo volvemos a validar estado en M2, cobertura en M4 y nueva tarifa en M7. Finalmente actualizamos en PostgreSQL con `actualizarCondicional`, invalidamos caché en Redis, guardamos `valorAnterior`/`valorNuevo` en `historial_reservas` y emitimos `reserva.modificada` a M8."*
- **En Modo Turbo (1:30):** Mostrar solo `reservationService.ts` (L341–L456) y reprogramar desde la UI.
- **Frase de pase a Teo (dicha por Gus):** *"Ahora, ¿qué pasa si el usuario directamente decide cancelar el viaje, qué reglas financieras entran con M7, cómo se ve todo en el frontend nuevo y cómo lo probamos automáticamente en navegador real? Eso lo explica Teo."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Qué pasa si la reserva ya fue activada hacia M5 y el usuario intenta reprogramarla?**
   - *Respuesta:* `reservationService.ts` (L379–L388) rechaza con `409 Conflict` porque `solicitudDespachoId` ya existe o el estado pasó a `ACTIVADA`.
2. **¿Siempre que hacen `PATCH` vuelven a llamar a M4 y M7?**
   - *Respuesta:* Solo si se modificaron `origen`, `destino` o `tipoVehiculo` (`reservationService.ts` L439); si solo cambia horario o zona horaria se revalida anticipación y M2, evitando llamadas innecesarias.
3. **¿Cómo evitan que un `PATCH` pise una cancelación que ocurrió 5 ms antes?**
   - *Respuesta:* Combinando dos capas: lock distribuido por reserva en Redis (`acquireLock` L349) + `actualizarCondicional` en PostgreSQL verificando el estado esperado en el `WHERE`.

#### 7. Material de profundización (Explicaciones y Glosario)
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Corrección de bugs de `PATCH`, locks de escritura en Redis y `actualizarCondicional` en PostgreSQL.
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — Fix de reprogramación en el modal frontend (`dataset.initialValue`) para cambiar solo vehículo o zona horaria.
- [guia_pruebas_manuales_tp2.md](../Explicaciones/TPI-Principal/guia_pruebas_manuales_tp2.md) — Casos de prueba de modificación (`PATCH`), cuerpo vacío (`400`) y conflicto tras activación (`409`).
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque D** (`UPDATE` condicional/OCC y auditoría `valorAnterior`/`valorNuevo`) y **Bloque E** (Locks Redis).

---

### Turno 7 — Teo (`Lopez, Mateo Jeremias`) — Cancelación, Cargo Tardío M7 (`RF-9.7`), Frontend (`Vista Cliente` / `Consola QA`) y E2E Playwright

#### 1. Datos clave
- **Rol:** Sus commits reales (`d47a094` `feat(RF-9.7)`) + responsable del rediseño Frontend y suite QA/E2E.
- **Requerimientos:** `RF-9.7`, `RNF-07`, `RNF-08`, `RNF-15`.
- **Tiempo:** **3:30 min** (Normal) / **1:45 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** `POST /reservas/:id/cancelar` en `src/routes/reservationRoutes.ts` (L55–L61) recibe `CancelarReservaSchema` (`src/controllers/reservationController.ts` L62: motivo obligatorio de al menos 3 caracteres) y responde con la reserva en estado `CANCELADA`. Además el propio Express sirve el frontend estático (`/` → `public/`) en `src/app.ts`.
- **Negocio:** `ReservationService.cancelarReserva` en `src/services/reservationService.ts` (L572) toma lock en Redis (`L588`), verifica propiedad (`L609`), estado cancelable (`L617`) y ausencia de despacho (`L625`). Calcula si la cancelación está dentro de la ventana gratuita (`freeCancellationMinutes = 60` min antes del viaje) o si es **cancelación tardía (`RF-9.7`)**, actualiza estado con `actualizarCondicional` (`L663`), invalida Redis e incrementa `reservasCancelacionesCounter`.
- **Persistencia:** `ReservationRepository.actualizarCondicional` (`src/repositories/reservationRepository.ts` L226) pasa `estado = 'CANCELADA'` y guarda `motivo_cancelacion` en PostgreSQL; `HistoryRepository.registrar` deja asentado el evento y el resultado del cargo en `historial_reservas`.
- **Servicios e infraestructura:**
  - Lock distribuido Redis (`acquireLock` + `releaseLock` con script Lua en `src/config/redis.ts` L118–L141) para que dos cancelaciones simultáneas no cobren dos veces.
  - **Frontend (`RNF-15`)** en `public/index.html` y `public/app.js`: **Vista Cliente** (con banner de feedback `#statusBanner`, chips rápidos, selector vehículo, reprogramación y modal `#modalCancel` con aviso de cargo tardío) + **Consola QA** (inspección HTTP, `2x Cancelar en paralelo` para probar idempotencia/locks).
  - **Testing (`RNF-07`):** **16 suites / 128 tests** en Jest + **5 tests E2E reales en Chromium** (`tests/e2e/e2e-server.ts` + `tests/e2e/reservas.spec.ts`, casos `E2E-1` a `E2E-5`).
- **Integración:** `M7Client.procesarCancelacion` (`src/clients/m7Client.ts` L144) llama a `POST /api/v1/cargos-cancelacion` en **M7 (Tarifas)**. Para lograr intercambiabilidad real en TP3, si M7 devuelve HTTP `409` (`CARGO_APLICADO`, L196) o HTTP `422` (`SIN_CARGO`, L205), no bloquea la cancelación de la reserva (`cargo_aplicado: 0`). Luego publica `reserva.cancelada` hacia **M8 / RabbitMQ**.

#### 3. Qué abrir en VS Code (en orden)
1. `src/services/reservationService.ts` (L572–L680)
2. `src/clients/m7Client.ts` (L144–L235)
3. `public/index.html` / `public/app.js` (modal `#modalCancel` + modos `#viewClient` / `#viewTech`)
4. `tests/e2e/reservas.spec.ts` (`E2E-1` a `E2E-5`)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Consola QA**, crear una reserva rápida (o tomar una de prueba secundaria para no cancelar la reserva principal de la demo) y tocar **`2x Cancelar en paralelo`** (`#btnCancelParallel`): mostrar que una gana/cancela y la otra no duplica cargo ni corrompe estado.
- Mostrar brevemente los 2 modos del Frontend (`Vista Cliente` vs `Consola QA`) y mencionar la corrida verificada de `npm run test:e2e` (`5 passed`).

#### 5. Guion de exposición + Frase de pase
> *"Me encargué de la cancelación con cargo tardío (`RF-9.7`), la interfaz web (`RNF-15`) y el testing QA (`RNF-07`). Cuando alguien llama a `POST /reservas/:id/cancelar`, `CancelarReservaSchema` exige un motivo válido y `ReservationService.cancelarReserva` toma un lock en Redis para garantizar que dos cancelaciones paralelas no disparen doble cobro. Evaluamos si falta menos que la ventana gratuita configurada; si es cancelación tardía, `M7Client.procesarCancelacion` informa a M7 (`POST /api/v1/cargos-cancelacion`), contemplando incluso respuestas `409` o `422` de M7 de forma no bloqueante para que el pasajero nunca quede trabado. Luego hacemos `actualizarCondicional` en PostgreSQL y emitimos `reserva.cancelada`.*
> *Todo esto el usuario lo opera desde `Vista Cliente` (o desde `Consola QA` para probar concurrencia con `2x Cancelar en paralelo`), respaldado por 128 tests en Jest y 5 flujos E2E reales en Playwright."*
- **En Modo Turbo (1:45):** Mostrar solo `reservationService.ts` (L588–L663) + `m7Client.ts` (L196–L205) y el modal `#modalCancel` en pantalla.
- **Frase de pase a Gus (dicha por Gus):** *"Ahora retomamos nuestra reserva principal que seguía `CONFIRMADA` (y que a Gianna como conductor todavía le dio `403`): vamos a ver cómo la activamos hacia M5 de manera segura y cómo dejamos el sistema preparado para Cloud."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Qué pasa si hacen doble clic rápido en "Cancelar" en una reserva con cargo tardío?**
   - *Respuesta:* El segundo request o espera/falla en `redisClient.acquireLock` (`reservationService.ts` L588) o encuentra la reserva ya `CANCELADA` en `actualizarCondicional` (L663), evitando cobrar dos veces en M7.
2. **¿Por qué toleran `409` y `422` en `M7Client.procesarCancelacion` sin tirar error 500?**
   - *Respuesta:* Porque en integración real M7 puede responder `409` si el cargo ya existía o `422` si no aplica cargo (`m7Client.ts` L196–L205); tratándolo como no bloqueante la cancelación en M9 igualmente queda consistente.
3. **¿Cómo prueban el Frontend si usa `fetch` real?**
   - *Respuesta:* Con Playwright (`tests/e2e/reservas.spec.ts`) levantando `tests/e2e/e2e-server.ts` (mock JWKS en `:18080` + app M9 real en `:18089`) y validando crear, reprogramar, cancelar, activar y Consola QA en Chromium real.

#### 7. Material de profundización (Explicaciones y Glosario)
- [Tarea 10 TP2.md](../Explicaciones/TPI-Principal/Tarea%2010%20TP2.md) — Reglas originales de cancelación financiera tardía (`RF-9.7`) e integración con M7 y auditoría (`RF-9.12`).
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — Tolerancia no bloqueante `409`/`422` en `M7Client.procesarCancelacion` y detalles de la suite E2E Playwright (`E2E-1`..`E2E-5`).
- [documentacion_frontend_y_guia_diseno.md](../Explicaciones/TPI-Principal/documentacion_frontend_y_guia_diseno.md) — Guía completa del frontend (`public/`), selectores DOM protegidos para tu rediseño sin romper Playwright.
- [explicacion_integracion_real_y_frontend.md](../Explicaciones/TPI-Principal/explicacion_integracion_real_y_frontend.md) — Diseño de `Vista Cliente` y `Consola QA` (`2x Cancelar en paralelo`).
- [guia_clics_frontend.md](./guia_clics_frontend.md) — Paso a paso exacto de qué botones tocar en la UI final durante el coloquio.
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque E** (Locks Redis + script Lua), **Bloque G** (M7 `409`/`422`) y **Bloque H** (Jest vs Playwright).
- [Pruebas/README.md](../Pruebas/README.md) — Prueba en vivo de cancelación tardía (`+40 min`) contra **M7 real** (`POST /api/v1/cargos-cancelacion` cobrando `800 ARS`).

---

### Turno 8 — Gus (`López, Gustavo Javier`) — Hilo Conductor 2, Activación Manual hacia M5 (`POST /reservas/:id/activar`) & Cloud Readiness

#### 1. Datos clave
- **Rol:** Hilo Conductor del Bloque 2 + Autor del commit base inicial (`ab5f09b`) + Activación hacia M5 y preparación Cloud.
- **Requerimientos:** `RF-9.9`, `RNF-08`, `RNF-18`, `RNF-20`.
- **Tiempo:** **3:00 min** (Normal) / **1:45 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** `POST /reservas/:id/activar` en `src/routes/reservationRoutes.ts` (L69–L75) restringido estrictamente a `['OPERADOR', 'SERVICIO', 'reservas-be', 'solicitud-be']` (un `CLIENTE` o `CONDUCTOR` recibe `403`). Entra por `ActivationController.activar` (`src/controllers/activationController.ts` L17).
- **Negocio:** `ActivationService.activarReserva` en `src/services/activationService.ts` (L30) verifica permisos privilegiados (`esAutorizado` L36), controla el estado actual de la reserva y, si ya tenía `solicitudDespachoId`, evita re-despachar duplicados. Mide duración con `reservasActivacionDuracionHistogram` y suma `reservasActivacionesCounter`.
- **Persistencia:** Usa `ReservationRepository.actualizarCondicional` (`src/repositories/reservationRepository.ts` L226) para asociar `solicitud_despacho_id` de forma atómica y `HistoryRepository.registrar` para auditar el envío a despacho. En preparación Cloud (`RNF-18`/`RNF-20`), `src/config/database.ts` (`pool` L92) habilita TLS (`DB_SSL=true` / `sslmode=require`, `rejectUnauthorized`) y sube `connectionTimeoutMillis` a `5000` ms para bases gestionadas (Supabase/Neon/RDS).
- **Servicios e infraestructura:** Adquiere un lock distribuido en **Redis** (`redisClient.acquireLock`, `src/services/activationService.ts` L46) por `id` de reserva para impedir que el operador y el scheduler disparen dos órdenes simultáneas a M5. Luego invalida la caché Redis (`redisClient.del`) para que `CONDUCTOR` ya pase el chequeo anti-IDOR.
- **Integración:** `M5Client.activarSolicitud` (`src/clients/m5Client.ts` L22) envía `POST /solicitudes/desde-reserva` hacia **M5 (Despacho)** enviando el header **`Idempotency-Key`** y token M2M (`getServiceToken`). Mapea `409` → `409 CONFLICTO`, `422` → `422 REGLA_INCUMPLIDA`, `400` → `DATOS_INVALIDOS`, y `401`/`403`/`404` → `503 SERVICIO_NO_DISPONIBLE` (igual que el contrato `0.2.0`) para permitir reintentos sin confundir al usuario.

#### 3. Qué abrir en VS Code (en orden)
1. `src/routes/reservationRoutes.ts` (L69–L75) + `src/controllers/activationController.ts` (L17–L28)
2. `src/services/activationService.ts` (L30–L120)
3. `src/clients/m5Client.ts` (L22–L65)
4. `src/config/database.ts` (L92–L115 — `DB_SSL` + `pool`)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- Mostrar primero en **Consola QA** que si se aprieta **Activar en M5** con token `CLIENTE` da `403`.
- Cambiar a **`OPERADOR`**, activar nuestra reserva principal (`POST /reservas/:id/activar`) → muestra `200 OK` con `solicitudDespachoId` asignado.
- **(Cierre del Anti-IDOR de Gianna):** Volver a un token **`CONDUCTOR`** y repetir `GET /reservas/:id` sobre esa misma reserva → **ahora sí devuelve `200 OK`** en vivo.
- **Demo Cloud en vivo (15 seg — `RNF-18` / `RNF-12`):** abrir `https://two026-08-tpi-m9-reservas.onrender.com/health` (o correr `curl -si`) mostrando `HTTP/2 200`, `database: "connected"` (Neon PostgreSQL TLS), header `Strict-Transport-Security`, `/docs` y `/reservas` → `401` (validación estricta JWKS `RS256` sin bypass en producción; *nota: si abrís la Consola QA en Render desde el navegador, pausá el adblock si bloquea el `fetch`*). Destacar que es **exactamente la misma imagen Docker** que la demo local.

#### 5. Guion de exposición + Frase de pase
> *"Pasamos al corazón operativo de M9: activar una reserva programada para que M5 le asigne un chofer (`POST /reservas/:id/activar`). En `reservationRoutes.ts` aplicamos RBAC estricto para que solo `OPERADOR`, `SERVICIO` o `solicitud-be` puedan activarla.*
> *En `ActivationService.activarReserva` tomamos un lock en Redis sobre la reserva para evitar carreras entre el operador y el scheduler automático; verificamos que no tenga ya un `solicitudDespachoId` y llamamos a `M5Client.activarSolicitud` enviando `Idempotency-Key` para garantizar que M5 no cree dos viajes iguales. Guardamos el ID de solicitud en PostgreSQL con `actualizarCondicional`, invalidamos Redis — por eso recién ahora el `CONDUCTOR` ve la reserva en `GET /reservas/:id` — y dejamos `pool` en `database.ts` preparado con `DB_SSL=true` para Postgres en la nube."*
- **En Modo Turbo (1:45):** Mostrar solo `activationService.ts` (L30–L70) + `m5Client.ts` (L22) + demo `OPERADOR` activa y `CONDUCTOR` pasa de `403` a `200`.
- **Frase de pase a Sol (dicha por Gus):** *"Nosotros le enviamos la solicitud a M5, pero M9 no decide solo si hubo chofer o no: M5 nos responde después por webhook, y además todo queda en una auditoría inmutable. Eso lo explica Sol."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Para qué mandan `Idempotency-Key` a M5 si ya tienen lock en Redis en M9?**
   - *Respuesta:* Defensa en profundidad: el lock en Redis evita que dos procesos de M9 disparen juntos, y la `Idempotency-Key` protege contra reintentos HTTP si `M5` procesó el `POST` pero se cortó la respuesta de red.
2. **¿La activación pasa automáticamente la reserva a `ACTIVADA`?**
   - *Respuesta:* Depende de la respuesta de M5 / webhook: al enviar despacho guarda `solicitudDespachoId` inmediatamente y el webhook de M5 confirma `ACTIVADA` o `VENCIDA` si no hubo conductor.
3. **¿Qué necesitaron cambiar en código para llevar PostgreSQL a un proveedor cloud?**
   - *Respuesta:* Solo parametrizar SSL en `src/config/database.ts` (`DB_SSL` / `sslmode=require` y `connectionTimeoutMillis` de 5000 ms) y `trust proxy` en `src/app.ts`; no hay nada hardcodeado. De hecho ya corre en vivo en **Render + Neon PostgreSQL** (`https://two026-08-tpi-m9-reservas.onrender.com`) con esa misma imagen Docker y configuración por variables de entorno sin tocar una línea de código.

#### 7. Material de profundización (Explicaciones y Glosario)
- [explicacion_commits_alineacion_g9.md](../Explicaciones/TPI-Principal/explicacion_commits_alineacion_g9.md) — Cambio de respuesta de activación al objeto `ReservaDTO` completo para compatibilidad con G9 y M5.
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Hardening de concurrencia en activación (`acquireLock` Redis + `actualizarCondicional`).
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — Preparación Cloud en PostgreSQL (`DB_SSL`, `sslmode=require`, timeout 5s) y variables de entorno externas.
- [explicacion_integracion_real_y_frontend.md](../Explicaciones/TPI-Principal/explicacion_integracion_real_y_frontend.md) — Contrato real con M5 (`POST /solicitudes/desde-reserva` con `Idempotency-Key`).
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque D** (`DB_SSL`), **Bloque E** (Lock Redis) y **Bloque G** (`Idempotency-Key`).
- [Pruebas/README.md](../Pruebas/README.md) — Ensayo de activación idempotente contra **M5 real** (`Dockerfile.m5`, MySQL + M2M Keycloak `grupo-04`).

---

### Turno 9 — Sol (`Fernández D'Elia, Sol`) — Webhook Idempotente de M5 (`POST /reservas/:id/despacho`) e Historial Inmutable (`RF-9.10`, `RF-9.12`)

#### 1. Datos clave
- **Rol:** Bloque 2 — Máquina de estados por callback externo y trazabilidad completa.
- **Requerimientos:** `RF-9.10`, `RF-9.12`.
- **Tiempo:** **2:30 min** (Normal) / **1:30 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:**
  - `POST /reservas/:id/despacho` (`src/routes/reservationRoutes.ts` L76–L82) exclusivo para `['SERVICIO', 'solicitud-be', 'reservas-be']`, atendido por `ActivationController.webhookDespacho` (`src/controllers/activationController.ts` L29).
  - `GET /reservas/:id/historial` (`src/routes/reservationRoutes.ts` L62–L68) accesible para `CLIENTE` (sus propios viajes), `OPERADOR` y `SERVICIO`, atendido por `ReservationController.historial` (`src/controllers/reservationController.ts` L229).
- **Negocio:**
  - `ActivationService.procesarWebhookDespacho` (`src/services/activationService.ts`) primero valida que si la reserva ya tenía `solicitudDespachoId`, el `solicitud_id` del webhook coincida (si difiere → `409 CONFLICTO`) y luego aplica la **máquina de estados finita e idempotente**: si `resultado === 'CONFIRMADA'` pasa `CONFIRMADA → ACTIVADA`; si es `'VENCIDA'` pasa a `VENCIDA`; si el mismo webhook llega repetido responde `200` sin duplicar eventos ni romper con `500`.
  - `ReservationService.consultarHistorial` (`src/services/reservationService.ts` L726) aplica anti-IDOR por `clienteId` para `CLIENTE` y devuelve la cronología ordenada.
- **Persistencia:**
  - `ReservationRepository.actualizarCondicional` (`src/repositories/reservationRepository.ts` L226) asegura en PostgreSQL que la transición de estado solo aplique desde el estado previo válido.
  - `HistoryRepository.registrar` (L14) y `listarPorReserva` (L58) en `src/repositories/historyRepository.ts` operan sobre la tabla **append-only** `historial_reservas` (`sql/01_init_schema.sql` L68, índice `idx_historial_reserva_id` L79): nunca se borra ni se edita una fila histórica.
- **Servicios e infraestructura:** Usa lock en Redis por `id` en el webhook e invalida la caché `GET /reservas/:id` (`redisClient.del`) al cambiar a `ACTIVADA`/`VENCIDA`.
- **Integración:** Es el punto de entrada asíncrono desde **M5 (Despacho)** hacia M9, y al concretar la transición dispara la notificación de cierre/activación hacia **M8 / RabbitMQ** (`reserva.activada` o `reserva.vencida`).

#### 3. Qué abrir en VS Code (en orden)
1. `src/routes/reservationRoutes.ts` (L62–L82)
2. `src/controllers/activationController.ts` (L29–L41)
3. `src/services/activationService.ts` (L158–L250)
4. `src/repositories/historyRepository.ts` (L14–L75)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- En **Consola QA** (pestaña `#tabActivate`), simular el callback de M5 con `#btnWebhook` (`solicitud_id` coincidente y `resultado: CONFIRMADA`, usando token `SERVICIO`) → la reserva pasa a **`ACTIVADA`**.
- Reenviar el mismo webhook para probar idempotencia, y luego abrir **Historial** (`#btnHistory` o desde Vista Cliente `#modalHistory`) para recorrer toda la línea de tiempo: creación → modificación → activación.

#### 5. Guion de exposición + Frase de pase
> *"Cuando M5 resuelve el despacho, nos avisa por `POST /reservas/:id/despacho`. Como es un callback entre backends, en `reservationRoutes.ts` solo admitimos `SERVICIO`, `solicitud-be` o `reservas-be`. En `ActivationService.procesarWebhookDespacho`, validamos el estado actual y ejecutamos la transición `CONFIRMADA → ACTIVADA` o `VENCIDA` mediante `actualizarCondicional` en PostgreSQL y lock en Redis, de forma idempotente por si M5 reintenta el webhook.*
> *Cada paso de la vida del viaje — creación, reprogramación, activación o cancelación — queda grabado en `historial_reservas` vía `HistoryRepository` con `actorRol`, `valorAnterior`, `valorNuevo` y timestamp, que el usuario o un operador consulta en `GET /reservas/:id/historial` verificando antes propiedad con anti-IDOR."*
- **En Modo Turbo (1:30):** Mostrar solo `activationService.ts` (L158) + `historyRepository.ts` (L58) y abrir `#modalHistory`.
- **Frase de pase a Agustín (dicha por Gus):** *"Hasta acá mostramos todo lo que pasa cuando un usuario o un operador aprieta un botón. Pero ¿qué pasa con las reservas cuando nadie está mirando: los recordatorios 1 hora antes, la auto-activación a 20 minutos y los vencimientos? Con eso y RabbitMQ cerramos con Agustín."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Qué pasa si M5 manda dos veces el webhook con `CONFIRMADA`?**
   - *Respuesta:* Como `procesarWebhookDespacho` verifica si ya está en `ACTIVADA` con ese mismo `solicitudDespachoId`, responde `200` de forma idempotente sin volver a escribir en historial ni re-notificar a M8.
2. **¿Un cliente puede ver el historial de la reserva de otro cliente?**
   - *Respuesta:* No; `ReservationService.consultarHistorial` (`L726`) chequea el `sub` igual que en `obtenerPorId`.
3. **¿Cómo aseguran que el historial sea realmente auditable?**
   - *Respuesta:* `HistoryRepository` solo expone `registrar` (INSERT) y `listarPorReserva` (SELECT); no existen métodos ni endpoints `UPDATE`/`DELETE` sobre `historial_reservas`.

#### 7. Material de profundización (Explicaciones y Glosario)
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Máquina de estados del webhook de despacho (`CONFIRMADA → ACTIVADA/VENCIDA`) y corrección de mapeo en `HistoryRepository`.
- [guia_pruebas_manuales_tp2.md](../Explicaciones/TPI-Principal/guia_pruebas_manuales_tp2.md) — Secuencia práctica para disparar webhook idempotente e inspeccionar el historial completo.
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque D** (Auditoría Inmutable *append-only* en `historial_reservas`) y **Bloque G** (Webhook idempotente y máquina de estados).

---

### Turno 10 — Agustín (`Benítez, Agustín Nicolas`) — Scheduler Automático, RabbitMQ (`movilidad.eventos`) & Notificaciones M8

#### 1. Datos clave
- **Rol:** Bloque 2 — Procesos autónomos en segundo plano y mensajería asíncrona desacoplada.
- **Requerimientos:** `RF-9.8`, `RF-9.9`, `RF-9.11`, `RNF-10`, `RF-8.8`.
- **Tiempo:** **3:00 min** (Normal) / **1:45 min** (Modo Turbo).

#### 2. Recorrido técnico obligatorio (5 capas del PDF)
- **API:** No depende de un endpoint HTTP manual; corre periódicamente desde el arranque en `src/index.ts` ejecutando `ReservationScheduler.ejecutarCiclo` (`src/services/schedulerService.ts` L185), aunque comparte métricas e infraestructura expuestas por `/health`.
- **Negocio:** `ReservationScheduler` en `src/services/schedulerService.ts` ejecuta tres procesos idempotentes en cada ciclo (`ejecutarCiclo` L185):
  1. **`procesarVencimientos` (L56 — `RF-9.11`):** Expira reservas pasadas que nunca llegaron a despacharse (`VENCIDA`).
  2. **`procesarRecordatorios` (L121 — `RF-9.8`):** Envía el recordatorio previo (ventana configurable, 60 min) **una sola vez** por viaje.
  3. **Auto-activación (`RF-9.9`):** Detecta reservas dentro de la ventana de despacho (20 min antes) y delega en `ActivationService.activarReserva` para solicitar móvil a M5.
- **Persistencia:** Usa queries dedicadas en `src/repositories/reservationRepository.ts`:
  - `obtenerVencidasParaExpirar` (L400) + `actualizarCondicional` (L226).
  - `obtenerPendientesDeRecordatorio` (L329) con índice compuesto `idx_reservas_recordatorio` (`sql/01_init_schema.sql` L65) + `marcarRecordatorioEnviado` (L367, `UPDATE ... WHERE recordatorio_enviado_en IS NULL`) para garantizar **envío único**.
  - `obtenerPendientesDeActivacion` (L291).
- **Servicios e infraestructura:**
  - **Locks en Redis** para evitar que en entornos multirréplica (ej. 2 contenedores de M9) dos instancias disparen el mismo recordatorio o vencimiento al mismo tiempo.
  - **RabbitMQ (`src/config/rabbitmq.ts`)**: `RabbitMQManager.publishEvent` (L87) publica mensajes JSON persistentes (`appId: 'M9'`) en el exchange tipo **topic** **`movilidad.eventos`** con `evento_id` UUID (`reserva.creada`, `reserva.confirmada`, `reserva.modificada`, `reserva.recordatorio`, `reserva.cancelada`, `reserva.activada`, `reserva.vencida`). Si se cae la conexión, `ensureConnected` (L16) permite recuperar el canal desde `/health`.
- **Integración:** `M8Client.notificarEvento` (`src/clients/m8Client.ts` L34) prioriza publicar en **RabbitMQ** (`if (publishedToBroker)` L91) para desacoplar las notificaciones; si el broker no estuviera disponible (o en modo fallback configurado), envía el evento en formato `EventoEntrada` camelCase por HTTP `POST /api/v1/eventos` hacia **M8 (Notificaciones)**.

#### 3. Qué abrir en VS Code (en orden)
1. `src/services/schedulerService.ts` (L56–L195)
2. `src/repositories/reservationRepository.ts` (L291–L415)
3. `src/config/rabbitmq.ts` (L16–L105)
4. `src/clients/m8Client.ts` (L34–L110)

#### 4. Qué mostrar en vivo (UI / Consola QA)
- Mostrar en `Consola QA` que el estado `RabbitMQ` está en verde y señalar en los logs de Docker/terminal los eventos JSON estructurados publicados en `movilidad.eventos` (con `evento_id` UUID, `appId: 'M9'` y `routingKey`), explicando los 3 ciclos de `ReservationScheduler`.

#### 5. Guion de exposición + Frase de cierre
> *"Para cerrar el módulo, muestro cómo trabaja M9 en segundo plano y cómo notifica de forma asíncrona. En `src/services/schedulerService.ts`, `ReservationScheduler.ejecutarCiclo` corre tres tareas periódicas: `procesarVencimientos` para expirar reservas vencidas, `procesarRecordatorios` para avisar 1 hora antes del viaje, y la activación automática hacia M5 cuando faltan 20 minutos.*
> *Para que dos réplicas no manden dos recordatorios ni venzan dos veces, nos apoyamos en locks de Redis y en actualizaciones condicionales como `marcarRecordatorioEnviado` (`WHERE recordatorio_enviado_en IS NULL`) en PostgreSQL.*
> *Finalmente, cada evento del ciclo de vida viaja por `M8Client.notificarEvento`: primero intenta publicar en RabbitMQ (`RabbitMQManager.publishEvent`) sobre el exchange topic `movilidad.eventos` con `appId: 'M9'` y `evento_id` UUID para tolerar picos y desacoplarse de M8, y mantiene el fallback HTTP a `POST /api/v1/eventos`."*
- **En Modo Turbo (1:45):** Mostrar `schedulerService.ts` (`procesarRecordatorios` L121 y `ejecutarCiclo` L185) + `rabbitmq.ts` (`publishEvent` L87).
- **Cierre conjunto (Pablo o Gus):** *"Con esto recorrimos el ciclo completo de M9 — desde la creación con idempotencia, Keycloak, resiliencia, caché/locks en Redis y SQL atómico, hasta despacho con M5, auditoría y eventos en RabbitMQ — con 128 tests en Jest y 5 E2E reales en Playwright pasando. Quedamos atentos a sus preguntas."*

#### 6. 3 preguntas típicas del tribunal
1. **¿Cómo garantizan que `RF-9.8` no envíe dos recordatorios para la misma reserva?**
   - *Respuesta:* Triple barrera: query filtrada (`recordatorio_enviado_en IS NULL`, índice `idx_reservas_recordatorio`), lock en Redis por reserva, y `marcarRecordatorioEnviado` con `UPDATE` condicional en PostgreSQL (`reservationRepository.ts` L367).
2. **¿Qué diferencia hay entre notificar por RabbitMQ y por HTTP a M8?**
   - *Respuesta:* RabbitMQ desacopla a M9: si M8 se reinicia o está lento, el mensaje persiste en el exchange topic `movilidad.eventos` con `evento_id` UUID hasta ser consumido, sin trabar el endpoint ni el scheduler.
3. **¿Qué pasa si M8 no está escuchando la cola o el broker se desconectó?**
   - *Respuesta:* `M8Client.notificarEvento` evalúa el retorno booleano de `publishEvent` (`L91`) y puede caer al endpoint HTTP `POST /api/v1/eventos`, mientras `/health` intenta reconectar RabbitMQ mediante `ensureConnected()`.

#### 7. Material de profundización (Explicaciones y Glosario)
- [explicacion_commits_auditoria_tp2.md](../Explicaciones/TPI-Principal/explicacion_commits_auditoria_tp2.md) — Implementación de recordatorios `RF-9.8`, auto-expiración `RF-9.11` y corrección del doble envío en RabbitMQ + cierre limpio (*graceful shutdown*).
- [explicacion_avance_tp3.md](../Explicaciones/TPI-Principal/explicacion_avance_tp3.md) — Reconexión automática de RabbitMQ (`RabbitMQManager.ensureConnected`) con cooldown de 3000 ms desde `/health`.
- [explicacion_integracion_real_y_frontend.md](../Explicaciones/TPI-Principal/explicacion_integracion_real_y_frontend.md) — Formato real `EventoEntrada` camelCase hacia M8 Notificaciones.
- [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md) — **Bloque F** completo (RabbitMQ, `movilidad.eventos`, `appId: 'M9'`, `routingKey`, `evento_id` UUID y `ReservationScheduler`).
- [Pruebas/README.md](../Pruebas/README.md) — Verificación en vivo de mensajes en RabbitMQ (`15672`) y correos HTML reales de **M8 en Mailpit (`http://localhost:8025/`)**.

---

## 4. Chuleta de Emergencia para Hilos Conductores (Pablo y Gus)

Si el tribunal dispara una pregunta cruzada o le pregunta a alguien sobre otro archivo, usen esta tabla para **abrir el archivo exacto en 3 segundos** (y para ampliar cualquier concepto, clic de UI o comando en vivo, abran [glosario_tecnico_y_archivos_m9.md](./glosario_tecnico_y_archivos_m9.md), [mapa_arquitectura_final.html](./mapa_arquitectura_final.html), [guia_clics_frontend.md](./guia_clics_frontend.md) o [chuleta_comandos_coloquio.md](./chuleta_comandos_coloquio.md)):

| Si el profe pregunta... | Archivo a abrir | Símbolo / Línea exacta | Respuesta directa en 1 oración |
| :--- | :--- | :--- | :--- |
| **"¿Por qué no usan un ORM (TypeORM/Prisma) y usan `pg` crudo?"** | `src/repositories/reservationRepository.ts` + `sql/01_init_schema.sql` | `actualizarCondicional` (L226) | Porque necesitábamos `UPDATE` condicionales atómicos con `WHERE estado = $...` sin sobrecarga de ORM y manteniendo 100% SQL parametrizado contra SQL injection. |
| **"¿Cómo evitan Race Conditions / doble cobro / doble despacho?"** | `src/config/redis.ts` + `src/services/reservationService.ts` | `acquireLock` (L118), `releaseLock` (L141) | Lock distribuido en Redis con `SET NX EX` y liberación segura por script Lua verificando el `token` dueño del lock, más `UPDATE` condicional en PostgreSQL. |
| **"¿Qué pasa si se cae Redis?"** | `src/config/redis.ts` | `get` (L66), `acquireLock` (L118) | Cacheo degrada de forma segura sin romper lecturas, y en entorno de test/contingencia `RedisManager` posee manejo de desconexión controlada sin crashear Express. |
| **"¿Qué pasa si se cae RabbitMQ al arrancar antes que M9?"** | `src/config/rabbitmq.ts` + `src/controllers/healthController.ts` | `ensureConnected` (L16), `healthCheck` (L7) | M9 arranca igual y cada llamada a `GET /health` dispara `ensureConnected()` (con cooldown de 3s) para re-establecer el canal automáticamente. |
| **"¿Cómo verifican tokens JWT sin secretos hardcodeados?"** | `src/middlewares/auth.ts` | `jwksClient` (L9), `authenticateToken` (L60) | Descarga la clave pública según el `kid` desde JWKS de Keycloak (M1) y valida firma asimétrica `RS256`. |
| **"¿Dónde normalizan los roles de Keycloak?"** | `src/middlewares/auth.ts` | `extractAndNormalizeRoles` (L25) | Lee indistintamente `roles`, `realm_access.roles` y `resource_access[client].roles`. |
| **"¿Cómo hablan con otros módulos cuando no hay un usuario humano?"** | `src/clients/serviceToken.ts` | `getServiceToken` (L41) | Pide y cachea en memoria un token M2M usando OAuth2 `client_credentials` contra Keycloak. |
| **"¿Cómo previenen IDOR en `CLIENTE` y en `CONDUCTOR`?"** | `src/services/reservationService.ts` | `crearReserva` (L80), `obtenerPorId` (L322) | Para `CLIENTE` exige `user.sub === clienteId`; para `CONDUCTOR` bloquea con `403` hasta que la reserva esté activada en M5. |
| **"¿Qué tolerancias agregaron para ser intercambiables con otro M7?"** | `src/clients/m7Client.ts` | `procesarCancelacion` (L196, L205) | Si M7 responde `409` (`CARGO_APLICADO`) o `422` (`SIN_CARGO`) ante una cancelación tardía, lo trata como no bloqueante con `cargo_aplicado: 0`. |
| **"¿Qué pasa si M2, M4 o M5 están caídos?"** | `src/clients/httpClient.ts` | `HttpClient.request` (L31), `executeRequest` (L89) | Timeout por `AbortController` (L153), backoff exponencial en transitorios y Circuit Breaker (`opossum`) que devuelve `503`. |
| **"¿Cómo manejan errores de PostgreSQL (`22P02`, `23505`)?"** | `src/config/database.ts` + `src/middlewares/errorHandler.ts` | `mapDatabaseError` (L58), `errorHandler` (L6) | Mapean códigos SQL (`22P02` UUID inválido, `23505` duplicado) a `AppError` y devuelven `{ codigo, mensaje, detalle }`. |
| **"¿Cómo sabe el navegador a qué Keycloak redirigir sin hardcodear URLs?"** | `src/routes/healthRoutes.ts` + `public/app.js` | `GET /config` (`publicConfig` L39), `startKeycloakPkceLogin` | El frontend consulta `GET /config` al iniciar y ejecuta Authorization Code + PKCE `S256` contra esa URL/client públicos. |
| **"¿Cómo aseguran HTTPS y proxys inversos en la nube?"** | `src/app.ts` + `src/config/database.ts` | `trust proxy` / HSTS (L25), `pool` (L92) | Express activa `trust proxy` + header HSTS tras proxy HTTPS, y el pool de Postgres activa TLS con `DB_SSL=true` o `sslmode=require` (verificable en vivo en `https://two026-08-tpi-m9-reservas.onrender.com/health`). |
| **"¿Qué cobertura de tests automatizados tienen?"** | `tests/` | Jest (`npm test`) + Playwright (`npm run test:e2e`) | **16 suites / 128 tests** unitarios e integración en Jest + **5 flujos E2E** reales en navegador Chromium con Playwright. |
