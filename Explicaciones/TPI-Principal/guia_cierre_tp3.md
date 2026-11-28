# Hoja de Ruta y Guía Práctica para Cerrar el TP3 (Módulo 9 — Grupo 8)

**Fecha:** 28/11/2026  
**Objetivo:** Dejar claro qué ya tenemos resuelto para el TP3, qué falta exactamente según el enunciado oficial (`RNF-07`, `RNF-12`, `RNF-15`, `RNF-16`, `RNF-17`, `RNF-18`, `RNF-19`, `RNF-20`) y cómo ejecutar cada punto sin perder tiempo.

---

## 1. Diagnóstico rápido: ¿Cuánto del TP3 ya está hecho?

Buena noticia: **los 12 requerimientos funcionales de M9 (`RF-9.1` a `RF-9.12`) están 100% implementados**, y con el frontend + la integración real de los 6 módulos ya tenemos **~70-75% del TP3 avanzado**.

| Requerimiento | Qué exige el enunciado en TP3 | Estado actual en M9 (Grupo 8) | Qué falta para cerrarlo al 100% |
| :--- | :--- | :--- | :--- |
| **RF-9.1 .. RF-9.12** | Todo el dominio de reservas | ✅ **100% completo** | Solo mergear `integracion/contratos-reales` a `main` después del 30/11 |
| **Integración consorcio** | Operar con M1, M2, M4, M5, M7 y M8 reales | 🟡 **85% listo** (M2/M4/M5/M7/M8 reales ya probados en local) | Conectar al Keycloak M1 real del consorcio + re-probar cancelación tardía cuando M7-G6 suba `/cargos-cancelacion` |
| **RNF-15 (Usabilidad)** | Cliente web responsivo con estados claros (espera, confirmación, rechazo, cancelación, error y recuperación) | 🟡 **80% listo** (`public/` ya funciona y es responsivo) | Pulir UX para demo (orden de consola HTTP, vista más amigable al cliente/operador, login con M1 real o selector de rol claro) |
| **RNF-07 (Pruebas E2E)** | Pruebas **End-to-End** automatizadas en navegador | ⬜ **Pendiente** (tenemos 117 unit/integration, falta Playwright) | Agregar suite **Playwright** (`tests/e2e/`) probando el frontend contra M9 real |
| **RNF-18 + RNF-12 (Cloud + HTTPS)** | Ejecutar local y publicar en cloud **con HTTPS** sin cambiar código de negocio | ⬜ **Pendiente** (imagen OCI y env vars listas, falta deploy) | Desplegar imagen GHCR en cloud (Render/Railway/Fly.io) + DB/Redis/RabbitMQ gestionados + HTTPS + CORS restringido |
| **RNF-16 (Performance)** | Definir y medir al menos una meta del recorrido crítico | 🟡 **60% listo** (k6 + Grafana/OTel armados por 5to) | Definir meta formal del consorcio, correr k6 contra el entorno integrado/cloud y documentar resultados (p95, tasa de error) |
| **RNF-17 (CI/CD)** | Build, tests automáticos y publicación de imagen OCI | ✅ **90% listo** (CI + GHCR activos) | Sumar job opcional/workflow de E2E Playwright y mantener CI verde tras el merge |
| **RNF-19 (Privacidad y auditoría)** | Sin datos sensibles en logs/URLs, trazabilidad completa | ✅ **95% listo** (logs JSON sin tokens/secretos, historial completo) | Revisión final rápida de que el frontend/logs nunca impriman JWT en URLs ni logs |
| **RNF-20 (Documentación)** | README, diagramas, contratos, decisiones y procedimientos al día | 🟡 **80% listo** | Actualizar `README.md` final con URL cloud HTTPS, guía E2E, métricas k6 y diagrama de despliegue |

---

## 2. Plan paso a paso para terminar el TP3

### Paso 1 — Mergear integración real y cerrar cabos sueltos con el consorcio
1. **Apenas los de 5to año presenten (post 30/11):**
   ```bash
   cd 2026-08-TPI
   git checkout main
   git pull origin main
   git merge integracion/contratos-reales
   npm run build && npm test
   git push origin main
   ```
   *(Esto dispara automáticamente el pipeline de GHCR y actualiza `ghcr.io/frre-ds/m9_g8:latest` con los clientes reales).*
2. **Coordinar 3 puntos rápidos con los otros grupos del consorcio:**
   * **M1 (Keycloak oficial del consorcio):** pedir URL del realm (`KEYCLOAK_ISSUER`, `KEYCLOAK_JWKS_URI`, `KEYCLOAK_TOKEN_URI`), `client_id` y `client_secret` de nuestra cuenta de servicio `reservas-be` (con roles `SERVICIO` y `reservas-be`, y scopes `clientes.estado:read`, `tarifas:read`, `pagos:write`).
   * **M7 (Grupo 6):** consultar cuándo suben `POST /api/v1/cargos-cancelacion` (nuestro `m7Client.ts` ya está programado para ese contrato exacto) y volver a probar la cancelación tardía (`+40 min`).
   * **M8 (Grupo 10):** avisarles que en su `contract-security.util.ts` solo leen `payload.roles[0]` en vez de recorrer todo el array `roles` (si Keycloak M1 devuelve otro rol primero, M8 tiraría `403`).

---

### Paso 2 — Pulir el Frontend Web (`RNF-15`)
El frontend actual en `public/` (`http://localhost:8089/`) ya cumple la base de `RNF-15` (responsivo, banner de carga/éxito/error y botón Reintentar). Para dejarlo impecable en el TP3:
1. **Consola HTTP:** agregar botón o invertir orden para que sea cómodo leer en vivo (más nuevo arriba o abajo con auto-scroll).
2. **Flujo más claro de Cliente vs Operador:**
   * Si el consorcio expone Keycloak M1 con login web (OIDC Authorization Code + PKCE) o endpoint de token, agregar un botón **"Iniciar sesión con M1"** (o un pequeño formulario usuario/contraseña en dev que pida el token a M1 sin copiar/pegar de la terminal).
   * Mostrar badges de colores bien visibles por estado (`CONFIRMADA`, `ACTIVADA`, `CANCELADA`, `VENCIDA`) y cartel explicativo cuando se aplica cargo por cancelación tardía o cuando el cliente está bloqueado en M2.
3. **Prueba responsive:** verificar con DevTools del navegador en **375×812 (celular)** y **1440×900 (desktop)** que nada se corte ni desborde horizontalmente.

---

### Paso 3 — Agregar Pruebas End-to-End (E2E) con Playwright (`RNF-07`)
Es el requisito de testing nuevo del TP3 (complementa los 117 tests de Jest).

1. **Instalar Playwright en `2026-08-TPI`:**
   ```bash
   npm install -D @playwright/test
   npx playwright install chromium
   ```
2. **Crear `playwright.config.ts`** apuntando a `BASE_URL` (por defecto `http://localhost:8089`, configurable para correr también contra la URL cloud del Paso 4).
3. **Crear `tests/e2e/reservas.spec.ts` cubriendo 5 flujos reales de punta a punta en navegador:**
   * **E2E-1 (Flujo feliz cliente):** Cargar JWT de `CLIENTE` → completar formulario `+2h` → clic en `POST /reservas` → verificar banner `CONFIRMADA (201)`, tarifa visible y aparición en listado paginado.
   * **E2E-2 (Validación + recuperación RNF-15):** Seleccionar preset `+15 min` → clic en `POST /reservas` → verificar banner de error `RECHAZADA (422)` y botón **Reintentar** → corregir a `+2h` → verificar `201`.
   * **E2E-3 (Modificación + historial):** Sobre la reserva creada, cambiar vehículo (`AUTO` → `MOTO`) y zona horaria → verificar `MODIFICADA (200)` y consultar pestaña `GET Historial` viendo `RESERVA_MODIFICADA`.
   * **E2E-4 (Cancelación):** Cancelar con motivo válido → verificar `CANCELADA (200)` y que intentar cancelar de nuevo devuelve `409`.
   * **E2E-5 (Activación Operador + Webhook M5):** Con JWT `OPERADOR`, activar una reserva → verificar `DESPACHADA (200)` y `solicitudDespachoId` visible; luego con JWT `solicitud-be`, enviar webhook `CONFIRMADA` → verificar `ACTIVADA`.
4. **Agregar script en `package.json`:** `"test:e2e": "playwright test"`.
5. **Guardar evidencias:** reporte HTML de Playwright (`npx playwright show-report`) o capturas/trazas para mostrar en la defensa.

---

### Paso 4 — Despliegue en Cloud con HTTPS (`RNF-18` + `RNF-12`)
El código de M9 **no necesita ningún cambio** para ir a cloud (ya lee todo por variables de entorno y tiene `Dockerfile` + imagen OCI en GHCR).

#### Stack gratuito/simple recomendado para desplegar M9 en la nube
| Componente | Proveedor recomendado (Free Tier) | Qué te da |
| :--- | :--- | :--- |
| **API + Frontend M9** | **Render** (Web Service desde imagen Docker / repo) o **Railway** o **Fly.io** | **HTTPS automático (TLS)** (`RNF-12`) + deploy continuo desde `main` |
| **PostgreSQL** | **Neon** o **Supabase** (Postgres gestionado) | `DATABASE_URL` con SSL; correr `sql/01_init_schema.sql` una sola vez |
| **Redis** | **Upstash** (Redis serverless) | `REDIS_URL=rediss://...` (TLS); si no se configura, M9 igual tiene fallback seguro |
| **RabbitMQ** | **CloudAMQP** (plan Little Lemur gratuito) | `RABBITMQ_URL=amqps://...` + panel web de gestión |

#### Variables de entorno obligatorias en Cloud (`RNF-06` + `RNF-12`)
```env
NODE_ENV=production
PORT=8089
DATABASE_URL=postgresql://...
REDIS_URL=rediss://...
RABBITMQ_URL=amqps://...

KEYCLOAK_ISSUER=https://<dominio-m1-consorcio>/realms/ds-2026-realm
KEYCLOAK_JWKS_URI=https://<dominio-m1-consorcio>/realms/ds-2026-realm/protocol/openid-connect/certs
KEYCLOAK_TOKEN_URI=https://<dominio-m1-consorcio>/realms/ds-2026-realm/protocol/openid-connect/token
KEYCLOAK_CLIENT_ID=grupo-08
KEYCLOAK_CLIENT_SECRET=<secreto-real-en-panel-cloud-nunca-en-git>

CORS_ORIGIN=https://<tu-dominio-m9>,https://<dominio-frontend-consorcio>
USE_EXTERNAL_MOCKS=false

M2_CLIENTES_URL=https://<url-cloud-m2>
M4_UBICACION_URL=https://<url-cloud-m4>
M5_DESPACHO_URL=https://<url-cloud-m5>
M7_TARIFAS_URL=https://<url-cloud-m7>
M8_NOTIFICACIONES_URL=https://<url-cloud-m8>

ANTICIPACION_MINIMA_MINUTOS=30
ANTICIPACION_MAXIMA_DIAS=30
```

#### Checklist de verificación post-deploy (`RNF-12` + `RNF-18` + `RNF-19`)
* [ ] `https://<tu-dominio-m9>/health` responde `200` con `database: "connected"`, `redis: "connected"`, `rabbitmq: "connected"`.
* [ ] `https://<tu-dominio-m9>/` carga el frontend con candado HTTPS válido (sin warnings de contenido mixto).
* [ ] `https://<tu-dominio-m9>/docs` abre Swagger UI.
* [ ] Ningún secreto (`.env`, `KEYCLOAK_CLIENT_SECRET`, contraseñas DB) aparece en Git ni en logs.
* [ ] Los headers de seguridad (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy`) están presentes.
* [ ] El mismo `docker-compose` sigue levantando todo en local sin cambiar código (`RNF-18`).

---

### Paso 5 — Meta de Performance y Evidencia con k6 (`RNF-16`)
El enunciado pide que el consorcio defina y mida **al menos una meta del recorrido crítico**.

1. **Metas recomendadas para proponer/documentar en M9:**
   * **Meta 1 (Recorrido crítico — `POST /reservas`):** `p95 < 500 ms` (o `< 800 ms` en cloud free tier con llamadas externas), tasa de error `< 1%` bajo 20 usuarios virtuales concurrentes durante 1 minuto.
   * **Meta 2 (Lectura cacheada con Redis — `GET /reservas/:id`):** `p95 < 100 ms`, tasa de error `0%` demostrando la mejora del caché `RNF-11`.
   * **Meta 3 (Integridad bajo concurrencia — `RNF-08`):** 0 reservas/activaciones/cargos duplicados bajo solicitudes paralelas.
2. **Ejecutar k6** (reutilizando los scripts de `k6/` que ya están en el repo) apuntando a la instancia integrada o a la URL cloud HTTPS:
   ```bash
   BASE_URL=https://<tu-dominio-m9> k6 run k6/reservas-load.js
   ```
3. **Guardar evidencia:** tabla con `p50`, `p95`, `p99`, `RPS`, `% de error` y capturas de k6 / Grafana en un informe corto (por ej. `docs/evidencia-performance-tp3.md`).

---

### Paso 6 — Documentación Final y Preparación de la Defensa (`RNF-20`)
Actualizar el `README.md` de `2026-08-TPI` antes de entregar TP3 con:
1. **URL pública HTTPS** de M9 (`/`, `/docs`, `/health`).
2. **Diagrama de arquitectura y despliegue** (local vs cloud, mostrando Postgres, Redis, RabbitMQ, M1, M2, M4, M5, M7, M8).
3. **Cómo correr las 3 capas de pruebas:**
   * Unitarias + Integración (`npm test` → 117 tests)
   * Integración distribuida 6 módulos reales (`docker-compose.pruebas.yml`)
   * End-to-End Playwright (`npm run test:e2e`)
   * Performance k6 (`k6 run ...`)
4. **Decisiones técnicas y registro de contratos reales** (resumen de cómo nos integramos con G1, G4, G6, G10 y G14).

### Guion de Demo en Vivo para la Defensa TP3 (8-10 minutos)
1. Mostrar **M9 publicado en Cloud con HTTPS** (`/health` + `/docs` + Frontend `/`).
2. **Flujo completo en vivo:** crear reserva como Cliente → mostrar validación M2 + distancia M4 + tarifa M7 + correo/notificación real en M8.
3. **Seguridad y negocio:** mostrar rechazo `422` por cliente bloqueado en M2 o anticipación, y `403` anti-IDOR.
4. **Activación real en M5 + Concurrencia `RNF-08`:** apretar `⚡ 2x Activar` o `⚡ 2x Cancelar` en vivo y mostrar que solo dispara 1 operación.
5. **Calidad y Performance:** mostrar ejecución en verde de **Playwright E2E (`RNF-07`)**, resultados de **k6 (`RNF-16`)** y **logs estructurados / Grafana (`RNF-14`)**.

---

## 3. Sugerencia de reparto de tareas para el equipo (TP3)

| Frente | Responsables sugeridos | Entregable concreto |
| :--- | :--- | :--- |
| **Merge integración + coordinación consorcio (M1/M5/M7/M8)** | Pablo + Gabi | Rama `integracion/contratos-reales` mergeada a `main` y probada contra Keycloak M1 real |
| **Deploy Cloud + HTTPS (Render/Neon/Upstash/CloudAMQP)** | 1-2 personas (ej. Pablo / Fabri / Teo) | URL HTTPS funcionando 24/7 con `/health` 200 y variables configuradas |
| **Suite E2E Playwright (`RNF-07`) + pulido UI (`RNF-15`)** | 1-2 personas (ej. Gabi / Sol / Gianna) | `tests/e2e/reservas.spec.ts` pasando en Chromium + verificación móvil/desktop |
| **Corrida k6 (`RNF-16`) + Docs finales (`RNF-20`)** | 1-2 personas (ej. Gustavo / Mili / Avril / Agustín) | Informe con métricas p95/error + `README.md` final + diapos/guion de defensa |
