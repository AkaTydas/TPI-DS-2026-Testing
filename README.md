# 📚 Recursos, Coloquio Final y Documentación — TPI Grupo 8

Repositorio central de estudio, documentación técnica, pruebas y soporte del **Grupo 8** para la materia **Desarrollo de Software (UTN FRRe 2026)** sobre el **Módulo 9 (M9 — Reservas de Viajes)**.

---

# 🎯 CARPETA `Coloquio/` — EMPEZÁ POR ACÁ (GUÍA PARA EL COLOQUIO FINAL)

> [!IMPORTANT]
> **¿Para qué existe `Coloquio/` y cómo nos evaluan?**  
> Como evalúan dos profesores en paralelo, el **Grupo 8 expone 3.º**. La consigna exige que **todos los integrantes** demuestren y expliquen técnicamente, **como mínimo, 1 funcionalidad completa** recorriendo las 5 capas del sistema:  
> **API → Negocio → Persistencia → Servicios e Infraestructura → Integración**.  
>  
> **Nadie tiene que estudiarse los 40 archivos del repositorio.** Todo lo que necesitás para preparar tu parte en 1 o 2 días — guion, líneas exactas en VS Code, mapa interactivo, clics de la interfaz, glosario y comandos — está organizado en **5 documentos** dentro de [`./Coloquio/`](./Coloquio/).  
> **Pablo** (Bloque 1) y **Gus** (Bloque 2) hacen de **hilos conductores** para presentar, dar los pases y ayudar si el tribunal cruza preguntas.

### Cómo usar `Coloquio/` en 4 pasos

1. **Actualizá los dos repositorios en tu compu:** `git pull` en `TPI-DS-2026-Testing` (este repo) y en `2026-08-TPI` (el código real de M9).
2. **Buscá tu ficha** en [`guia_coloquio_10_integrantes.md`](./Coloquio/guia_coloquio_10_integrantes.md) para ver qué 3–4 archivos abrir en VS Code, qué decir y qué 3 preguntas te pueden hacer.
3. **Abrí [`mapa_arquitectura_final.html`](./Coloquio/mapa_arquitectura_final.html) en tu navegador local** *(doble clic desde tu compu, funciona 100% offline — en GitHub web se ve solo el código HTML)* y tocá **tu botón de Turno** arriba para ver iluminadas exactamente tus cajas y flechas.
4. **Practicá las pantallas y pruebas reales** con [`guia_clics_frontend.md`](./Coloquio/guia_clics_frontend.md), [`glosario_tecnico_y_archivos_m9.md`](./Coloquio/glosario_tecnico_y_archivos_m9.md) y — si querés levantar los **7 módulos reales en local** (`M1 Keycloak + M2 + M4 + M5 + M7 + M8 + M9`) junto a **Grafana LGTM** (`http://localhost:3005/`) — seguí [`Pruebas/README.md`](./Pruebas/README.md). Además, ya está publicado el **despliegue Cloud HTTPS en vivo** (`Render + Neon PostgreSQL TLS`) en `https://two026-08-tpi-m9-reservas.onrender.com/` (`/health`, `/docs`) para demostrar `RNF-18` y `RNF-12`.

---

## 📦 ¿Qué es cada uno de los 5 documentos de `Coloquio/`?

| # | Documento | Qué contiene y para qué usarlo |
| :-: | :--- | :--- |
| **1** | **[`guia_coloquio_10_integrantes.md`](./Coloquio/guia_coloquio_10_integrantes.md)** | **La biblia de tu exposición.** Trae las **10 fichas individuales** ya armadas con las 5 capas del PDF (**API → Negocio → Persistencia → Servicios/Infra → Integración**), archivos y líneas exactas de `2026-08-TPI`, guion hablado (**Modo Normal** y **Modo Turbo**), 3 preguntas típicas de tribunal con respuesta, links directos a las explicaciones técnicas en `Explicaciones/TPI-Principal/` y una **chuleta de emergencia** para Pablo y Gus. |
| **2** | **[`mapa_arquitectura_final.html`](./Coloquio/mapa_arquitectura_final.html)** | **Mapa visual interactivo de toda la arquitectura M9** (100% offline, con modo claro/oscuro para proyector y buscador). Arriba podés filtrar por **Flujo E2E** o por **tu Turno (1 al 10)**: al tocar tu turno se resaltan solo tus módulos y se dibujan flechas numeradas paso a paso (`PostgreSQL`, `Redis`, `RabbitMQ`, `Keycloak`, `M2..M8`). Haciendo clic en cualquier caja te dice qué hace *en criollo* y por qué existe. |
| **3** | **[`guia_clics_frontend.md`](./Coloquio/guia_clics_frontend.md)** | **Paso a paso de qué tocar en la interfaz web final** (`Vista Cliente` estilo Uber + `Consola QA`). Explica cómo iniciar sesión y cambiar de rol (`CLIENTE`, `OPERADOR`, `CONDUCTOR`, `SERVICIO`), cómo levantar el frontend **con Docker o sin contenedores** (`e2e-server.ts`), y la secuencia exacta de clics de los **10 turnos** separando la reserva principal de la reserva de cancelación para no pisarse en vivo. |
| **4** | **[`glosario_tecnico_y_archivos_m9.md`](./Coloquio/glosario_tecnico_y_archivos_m9.md)** | **Diccionario *en criollo* + mapa de todo `2026-08-TPI`.** Traduce **42 conceptos técnicos** (`JWT/JWKS RS256`, `PKCE S256`, `RBAC`, `Anti-IDOR`, `Redis Cache-Aside / Locks NX + Lua`, `RabbitMQ movilidad.eventos`, `Circuit Breaker opossum`, `UPDATE condicional / OCC`, `OpenAPI 0.2.0`, `Zod`, `OpenTelemetry`, `Jest / Playwright`) con *"en criollo / para qué se usa / dónde verlo / frase corta para el profe"*, más qué hace cada carpeta y archivo del proyecto. |
| **5** | **[`chuleta_comandos_coloquio.md`](./Coloquio/chuleta_comandos_coloquio.md)** | **Manual operativo para la terminal.** Trae el checklist 15 minutos antes de exponer, los comandos de `docker-compose.yml`, `docker-compose.integrado.yml` (con M2/M7 reales y Grafana), **modo sin Docker**, comandos `npm` / `tsc` / Jest (**128 tests**) / Playwright (**5 E2E**), un **Plan B completo en `curl`** por si falla la UI, queries de inspección en `psql` / `redis-cli` / RabbitMQ y salvavidas de emergencia. |

---

## 👥 Integrantes y Roles del Coloquio Final — Grupo 8 (UTN FRRe 2026)

Orden oficial de exposición en vivo (**Bloque 1** conducido por **Pablo**, **Bloque 2** conducido por **Gus**):

| Turno | Integrante | Legajo | Conducción | Funcionalidad y Flujo Asignado en el Coloquio (M9) |
| :-: | :--- | :-: | :-: | :--- |
| **1** | **Sanabria Cayre, Ernesto Pablo** *(Pablo)* | `28909` | **Hilo Conductor 1** | Apertura + Creación de Reserva (`POST /reservas`), Zod (`UbicacionEntrada`), Idempotencia (`201`/`200`/`409`) y orquestación M2/M4/M7 (`RF-9.1`–`9.3`, `RF-9.6`). |
| **2** | **Maciel Sanchez, Gabriel Angel** *(Gabi)* | `28872` | Bloque 1 | Seguridad Federada con Keycloak (M1): JWKS `RS256`, normalización de roles, RBAC mínimo privilegio, M2M `client_credentials`, `GET /config`, PKCE `S256` y HSTS (`RNF-06`, `RNF-12`). |
| **3** | **Alcaraz, Fabricio Nahuel** *(Fabri)* | `29192` | Bloque 1 | Resiliencia HTTP (`HttpClient`, Circuit Breaker `opossum`, `AbortController`, backoff) + adaptadores M2 (`422 CLIENTE_INEXISTENTE`), M4 (`geocodificar` + ruta) y caché Redis M7 (`RNF-13`, `RNF-11`). |
| **4** | **Rosin, Gianna Florencia** *(Gianna / Kiara)* | `28951` | Bloque 1 | Consulta por ID (`GET /reservas/:id`), patrón Cache-Aside Redis (TTL 60s + invalidación `del`) y Protección Anti-IDOR (`CLIENTE` por `sub` y `CONDUCTOR` `403 → 200` tras activación) (`RF-9.4`, `RNF-11`). |
| **5** | **Machuca, Avril Micaela** *(Avril)* | `29061` | Bloque 1 | Listado Paginado (`GET /reservas`, headers `DS-04`), trazabilidad `X-Request-Id`, `errorHandler` uniforme, Logger JSON, métricas OpenTelemetry y `GET /health` con reconexión RabbitMQ (`RNF-03`, `RNF-14`, `RNF-19`). |
| **6** | **Salas, Milagros Nadir** *(Mili)* | `28816` | Bloque 2 | Reprogramación (`PATCH /reservas/:id`), reglas de estado editable, revalidación de anticipación + M2/M4/M7, `actualizarCondicional`, invalidación Redis y auditoría `valorAnterior`/`valorNuevo` (`RF-9.5`, `RF-9.12`). |
| **7** | **Lopez, Mateo Jeremias** *(Teo)* | `29868` | Bloque 2 | Cancelación (`POST /reservas/:id/cancelar`), Cargo Tardío M7 (`RF-9.7` con tolerancia `409`/`422`), Lock Redis + Lua, Frontend (`Vista Cliente` / `Consola QA`) y suite Playwright E2E (`RNF-07`, `RNF-08`, `RNF-15`). |
| **8** | **López, Gustavo Javier** *(Gus)* | `28818` | **Hilo Conductor 2** | Activación Manual hacia M5 (`POST /reservas/:id/activar`), Lock Redis anti-doble despacho, `Idempotency-Key`, cierre `CONDUCTOR 200`, preparación Cloud (`DB_SSL`) y cierre del grupo (`RF-9.9`, `RNF-18`, `RNF-20`). |
| **9** | **Fernández D'Elia, Sol** *(Sol)* | `29286` | Bloque 2 | Webhook idempotente desde M5 (`POST /reservas/:id/despacho`, validación `solicitud_id` `409` + transición `CONFIRMADA → ACTIVADA/VENCIDA`) e Historial Inmutable (`GET /reservas/:id/historial`) (`RF-9.10`, `RF-9.12`). |
| **10** | **Benítez, Agustín Nicolas** *(Agustín)* | `28372` | Bloque 2 | Scheduler Automático (`ReservationScheduler`: vencimientos `RF-9.11`, recordatorios únicos `RF-9.8`, auto-activación `RF-9.9`) + RabbitMQ (`movilidad.eventos`, `appId: 'M9'`) + M8 Notificaciones (`RNF-10`). |

---

## 📂 Estructura del Repositorio

```text
.
├── Coloquio/            # 👈 Kit completo para preparar y operar el Coloquio Final (5 docs + mapa HTML)
├── Explicaciones/       # Documentación técnica generada durante todo el desarrollo
│   ├── TPI-Principal/   # Tareas TP1/TP2/TP3, auditorías, contratos OpenAPI, frontend e integración real
│   └── TPI-Investigacion/# Manual de la Saga, auditorías de hardening y material del TP de Investigación
├── Pruebas/             # Stack Docker Compose para probar 7 módulos reales en local (M1 + M2 + M4 + M5 + M7 + M8 + M9)
├── Documentacion/       # Base documental original de investigación
├── Implementacion/      # PoC de investigación aprobada con 10 (Saga Orquestada + Database per Service)
└── Tareas/              # Consignas de cátedra y distribución histórica de tareas
```

### Detalle de carpetas

- **`Coloquio/`**: Material principal actualizado al contrato **OpenAPI `0.2.0`** (`16/16` suites · `128` tests Jest y `5` E2E Playwright) para preparar cada uno de los 10 turnos del coloquio final.
- **`Pruebas/`**: Entorno local autocontenido ([ver guía de instalación](./Pruebas/README.md)) con `docker-compose.pruebas.yml`, `Dockerfile.m5` y `seed-integracion.sh` para levantar los **7 módulos reales en Docker** (**Keycloak M1 + M2 + M4 + M5 + M7 + M8 + M9**) junto con **Grafana LGTM (`http://localhost:3005/`, dashboard M9 + Prometheus/Tempo/Loki con los 6 módulos instrumentados)**, emitir tokens RS256 reales, loguearse en `http://localhost:5173/` y ver emails reales en Mailpit (`http://localhost:8025/`). Incluye **[`guia_pruebas_10_integrantes.md`](./Pruebas/guia_pruebas_10_integrantes.md)** con todos los escenarios completos para ensayar los 10 turnos en una sola guía, más la verificación del despliegue Cloud HTTPS en vivo (`https://two026-08-tpi-m9-reservas.onrender.com/`).
- **`Explicaciones/TPI-Principal/`**: Resoluciones detalladas de las tareas del Módulo 9 (`Tarea_Keycloack.md`, `informe_resiliencia_circuit_breaker-Fabricio.md`, `tarea_1.md`, `tarea_3.md`, `tarea_4_permiso_conductor.md`, `Tarea 10 TP2.md`), explicaciones de commits (`explicacion_commits_alineacion_g9.md`, `explicacion_commits_auditoria_tp2.md`, `explicacion_integracion_real_y_frontend.md`, `explicacion_avance_tp3.md`), guía de rediseño del frontend (`documentacion_frontend_y_guia_diseno.md`) y guías de pruebas manuales. Todas están enlazadas por tema desde las fichas de `Coloquio/guia_coloquio_10_integrantes.md`.
- **`Explicaciones/TPI-Investigacion/`** e **`Implementacion/`**: Respaldo documental y Prueba de Concepto (PoC) ejecutable en TypeScript + SQLite nativo (`m9_reservas.db`, `m7_pagos.db`, `m5_despacho.db`) sobre **Patrón Saga Orquestado (`ActivationSagaOrchestrator`)** y **Database per Service**, instancia ya **aprobada :D** *(no hace falta correrla para el coloquio de M9)*.
- **`Documentacion/` y `Tareas/`**: Enunciados PDF originales, planes de acción y distribución de tareas de entregas anteriores.

---

## 💡 Buenas Prácticas del Repositorio

1. **Sincronizar siempre al empezar:** ejecutar `git pull origin main` antes de editar o estudiar.
2. **Respetar las carpetas:** material de defensa final en `Coloquio/`; análisis técnicos de M9 en `Explicaciones/TPI-Principal/`.
3. **No tocar nada sin avisar si ya está en curso el coloquio:** cualquier corrección o ajuste de guion se acuerda por el grupo antes de pushear.
