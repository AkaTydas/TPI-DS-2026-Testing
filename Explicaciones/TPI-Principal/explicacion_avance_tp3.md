# Explicación de Avance TP3 — Módulo 9 (Reservas Programadas)

Este documento resume todo lo que se implementó en el repositorio principal (`2026-08-TPI`, rama `main`, cambios locales listos para revisar y commitear) para dejar cubierto el **TP3** — exceptuando el punto de métricas/Grafana de 5.º año y el deploy efectivo a la nube con URLs reales de los demás grupos (porque todavía no están desplegados).

---

## Resumen Ejecutivo: ¿Qué quedó listo y qué queda pendiente?

| Área del TP3 | Estado | Qué se hizo |
| :--- | :--- | :--- |
| **1. Pruebas E2E en navegador real (Playwright)** | Completo | Servidor autónomo de E2E (`18080` + `18089`) y 5 casos reales en Chromium (`E2E-1` a `E2E-5`). |
| **2. Login OIDC Keycloak desde el Frontend** | Completo | Flujo Authorization Code + **PKCE (S256)** con `GET /config` público y botón dedicado en `#modalSession`. |
| **3. Hardening Cloud / HTTPS / Postgres** | Preparado | Soporte `DB_SSL`, `trust proxy`, header HSTS condicional, timeout Postgres 5s, reconexión RabbitMQ en `/health`, tolerancia `409`/`422` en M7. |
| **4. Documentación (`README.md`)** | Actualizado | Contratos entre módulos, variables cloud, `GET /config`, instrucciones de Jest y Playwright. |
| **5. Deploy Cloud + URLs entre grupos + Grafana** | Pendiente externo | Requiere URLs desplegadas de los otros módulos y revisión de umbrales de Grafana con 5.º año. |

---

## 1. Preparación Cloud, Postgres, HTTPS y Salud (`RNF-20` y resiliencia)

### 1.1. Soporte SSL/TLS para PostgreSQL gestionado en la nube
- **Archivos:** `src/config/env.ts`, `src/config/database.ts`, `.env.example`.
- **Qué cambia:**
  - En `src/config/env.ts` se agregaron `config.database.ssl` y `config.database.sslRejectUnauthorized`.
  - Se activa SSL automáticamente si `DB_SSL=true` o si `DATABASE_URL` contiene `sslmode=require`.
  - Con `DB_SSL_REJECT_UNAUTHORIZED=false` se permite trabajar con certificados autofirmados de proveedores cloud gratuitos si hace falta.
  - En `src/config/database.ts`, cuando `ssl` está activo se pasa `{ rejectUnauthorized: config.database.sslRejectUnauthorized }` al `Pool` de `pg`.
  - Además, el `connectionTimeoutMillis` fuera de entorno `test` subió a `5000` ms (`300` ms en `test`) para tolerar latencia de red o *cold starts* en bases en la nube.

### 1.2. Proxy reverso y HSTS en Express
- **Archivo:** `src/app.ts`.
- **Qué cambia:**
  - `app.set('trust proxy', 1)` para que Express confíe en el primer proxy reverso (Render, Railway, Nginx, Cloudflare, etc.) y reconozca `req.secure` y `X-Forwarded-Proto`.
  - Cuando `req.secure` es `true` o `req.headers['x-forwarded-proto'] === 'https'`, se envía el header:
    `Strict-Transport-Security: max-age=31536000; includeSubDomains`.

### 1.3. Reconexión automática de RabbitMQ desde `/health`
- **Archivos:** `src/config/rabbitmq.ts`, `src/controllers/healthController.ts`.
- **Qué cambia:**
  - Se agregó `RabbitMQManager.ensureConnected(): Promise<boolean>` en `src/config/rabbitmq.ts`, con un cooldown de `3000` ms (`lastFailedAttemptAt`) para evitar tormentas de reintentos si el broker está caído.
  - `healthCheck` (`GET /health`) invoca `await rabbitClient.ensureConnected()` antes de informar el estado, logrando auto-recuperación si RabbitMQ levantó después del backend o sufrió un corte transitorio.

### 1.4. Endpoint público `GET /config` para el Frontend
- **Archivos:** `src/config/env.ts`, `src/controllers/healthController.ts`, `src/routes/healthRoutes.ts`.
- **Qué cambia:**
  - `src/config/env.ts` suma `KEYCLOAK_PUBLIC_URL` (`config.keycloak.publicUrl`) y `KEYCLOAK_FRONT_CLIENT_ID` (`config.keycloak.frontClientId`, por defecto `'m9-front'`).
  - Se expuso `GET /config` (público, sin token), atendido por `publicConfig` en `healthController.ts`, que devuelve JSON con:
    ```json
    {
      "keycloakUrl": "...",
      "keycloakRealm": "...",
      "keycloakFrontClientId": "m9-front",
      "anticipationMinMinutes": 30,
      "freeCancellationMinutes": 60
    }
    ```
  - Esto evita hardcodear URLs de Keycloak o reglas de tiempo en el navegador: el frontend se autoconfigura según el entorno (local, Docker o Cloud).

---

## 2. Intercambiabilidad real con Módulo 7 (`src/clients/m7Client.ts`)

- **Archivo:** `src/clients/m7Client.ts`.
- **Problema que resuelve:** Si el otro equipo que implementa M7 (Tarifas y Facturación) devuelve HTTP `409` (`CARGO_APLICADO`) o HTTP `422` (`SIN_CARGO`) ante una cancelación ya procesada o sin cargo, antes se disparaba un error que podía trabar la cancelación.
- **Solución:** En el `catch` de `M7Client.procesarCancelacion`, se manejan de forma no bloqueante ambos códigos sin lanzar `AppError`:
  - HTTP `409` → retorna resultado controlado con estado `'CARGO_APLICADO'` y `cargo_aplicado: 0`.
  - HTTP `422` → retorna resultado controlado con estado `'SIN_CARGO'` y `cargo_aplicado: 0`.
- **Prueba agregada:** Nuevo test unitario específico en `tests/unit/m7Client.test.ts` + test de `GET /config` en `tests/integration/health.test.ts`.

---

## 3. Frontend: Login Keycloak OIDC + PKCE y bugfix en reprogramación

- **Archivos:** `public/index.html`, `public/app.js`.
- **Login real con Keycloak (Authorization Code + PKCE S256):**
  - En `#modalSession` se incorporó el botón `#btnKeycloakLogin` ("Iniciar sesión con Keycloak") y el texto informativo `#oidcConfigHint`.
  - Al cargar la página, `loadPublicOidcConfig()` consulta `GET /config`.
  - `startKeycloakPkceLogin()` genera `code_verifier`, `code_challenge` (SHA-256 usando Web Crypto API) y `state`, los guarda temporalmente y redirige a Keycloak.
  - Al volver con `?code=...&state=...`, `handleKeycloakCallbackIfPresent()` intercambia el código por el `access_token` contra Keycloak, lo aplica en la sesión de la UI y limpia la URL.
  - `#btnClearToken` también limpia el estado de sesión OIDC al cerrar sesión.
  - Se conservó intacto el flujo manual (pegar JWT o pedir token al JWKS mock local desde Consola QA) para pruebas rápidas sin Keycloak externo.
- **Fix en reprogramación (`openRescheduleModal` / `handleClientPatch`):**
  - Se usó `dataset.initialValue` en `#mPatchFechaLocal` para detectar si la persona realmente editó la fecha/hora. Si solo cambia vehículo o zona horaria, ya no envía una fecha truncada o sin cambios que generaba errores innecesarios.

---

## 4. Suite E2E real con Playwright (`tests/e2e/`)

- **Archivos:** `package.json`, `playwright.config.ts`, `tests/e2e/e2e-server.ts`, `tests/e2e/reservas.spec.ts`.
- **Dependencias y scripts:** Se instaló `@playwright/test` con Chromium y se agregó `"test:e2e": "playwright test"` en `package.json`.
- **Cómo funciona `tests/e2e/e2e-server.ts`:**
  - Levanta un mock JWKS en `:18080` (configurable con `E2E_JWKS_URL`) capaz de firmar JWT válidos para distintos roles.
  - Levanta la app real de M9 en `:18089` (configurable con `E2E_BASE_URL`) con `USE_EXTERNAL_MOCKS=true`.
- **Los 5 flujos verificados en Chromium (`tests/e2e/reservas.spec.ts`):**
  1. **E2E-1:** Login con JWT de `CLIENTE`, creación de reserva desde la Vista Cliente usando chips/selectores reales y verificación en la lista de reservas.
  2. **E2E-2:** Reprogramación (`PATCH`) desde el modal `#modalReschedule` y verificación del cambio de vehículo/fecha.
  3. **E2E-3:** Cancelación (`POST /reservas/:id/cancelar`) desde `#modalCancel` con motivo y verificación del estado `CANCELADA`.
  4. **E2E-4:** Activación (`POST /reservas/:id/activar` en M5) y visualización de transición/historial en `#modalHistory`.
  5. **E2E-5:** Cambio a **Consola QA** (`#btnModeTech`), ejecución de flujo técnico / idempotencia / inspección de consola HTTP y banner de estado.

---

## 5. Alineación Final al Contrato OpenAPI `0.2.0` (Consorcio / Grupo 9)

- **`openapi.yaml` idéntico bit a bit:** Sincronizado con `openapi.yaml` `0.2.0` de Grupo 9 (`401`, `403`, `503`, `409` en `/despacho`, `UbicacionEntrada`, sin menciones viejas a Render/mocks).
- **Webhook M5 (`src/services/activationService.ts`):** Valida que si la reserva ya tiene `solicitudDespachoId`, el `solicitud_id` entrante coincida; si difiere devuelve `409 CONFLICTO`.
- **Errores M5 (`src/clients/m5Client.ts`) y M2 (`src/clients/m2Client.ts`):** `M5Client` mapea `409`/`422`/`400` como errores de negocio y `401`/`403`/`404` como `503 SERVICIO_NO_DISPONIBLE`; `M2Client` mapea `404`/`400` a `422 REGLA_INCUMPLIDA` (`CLIENTE_INEXISTENTE`).
- **Direcciones en texto + geocodificación M4 (`src/clients/m4Client.ts`, `reservationController.ts`, `reservationService.ts`):** `UbicacionEntradaSchema` acepta `Direccion` o `string` (geocodificado vía `POST /api/v1/geocodificaciones` con `coincidencias: []` → `422 FUERA_DE_COBERTURA` y `[400, 422, 429]` → `SOLICITUD_RECHAZADA_POR_M4`).
- **RabbitMQ M8 (`src/config/env.ts`, `rabbitmq.ts`, `.env.example`, `docker-compose.yml`):** Exchange por defecto actualizado a `movilidad.eventos` y agregado `appId: 'M9'` al publicar eventos.

---

## 6. Resultados de Verificación Ejecutados

Después de todas las adaptaciones descriptas, se corrieron las verificaciones completas y todas pasaron sin errores:

| Verificación | Comando | Resultado observado |
| :--- | :--- | :--- |
| Contrato bit a bit | `diff -q openapi.yaml ../Pruebas-Integracion/2026-09-TPI/api/openapi.yaml` | Idéntico (`0` diferencias) |
| Sintaxis Frontend | `node --check public/app.js` | Código de salida `0` |
| Compilación TypeScript | `npm run build` | Código de salida `0` (`0` errores) |
| Suite Jest (unit + integration) | `npm test` | **16/16 suites** pasadas, **128/128 tests** pasados |
| Suite E2E Playwright (Chromium) | `npm run test:e2e` | **5/5 tests** pasados (`9.9s`) |

Además se comprobó con `git status -s` que no se modificó ningún archivo de infraestructura/Grafana de 5.º año.
