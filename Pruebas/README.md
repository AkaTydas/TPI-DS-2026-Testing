# Guía de Pruebas de Integración Real (7 Módulos en Docker Local)

Esta carpeta contiene los **3 archivos** necesarios para levantar en local el stack completo de integración real con **M9 (Grupo 8)** conectado contra las implementaciones reales de **M1 (Keycloak), M2, M4, M5, M7 y M8** (todos en `main`, sin modificar ninguna línea de sus repositorios):

- `docker-compose.pruebas.yml` — Orquesta los **7 módulos reales**, sus bases de datos (PostgreSQL, MongoDB, MySQL), Redis, RabbitMQ (`movilidad.eventos`) y Mailpit.
- `Dockerfile.m5` — Imagen Docker adaptada para M5 (Grupo 4): conserva `prisma` CLI para inicializar MySQL y configura el verificador JWKS/M2M (`grupo-04`) contra Keycloak M1 real sin tocar el repo `2026-04-TPI`.
- `seed-integracion.sh` — Verifica la salud de los **7 módulos**, obtiene JWT `RS256` reales desde **M1 Keycloak**, crea perfiles activos y un cliente bloqueado en M2, registra correos en M8 y verifica las reglas activas de tarifa/cancelación en M7.

> **¿Querés probar TODOS los escenarios de los 10 integrantes uno por uno (en Discord/ensayo)?**  
> Abrí **[`guia_pruebas_10_integrantes.md`](./guia_pruebas_10_integrantes.md)**: tiene el checklist completo turno por turno (validaciones, M2/M4/M5/M7/M8, Circuit Breaker, Redis, locks `2x`, webhook, historial y scheduler) sin tener que saltar entre documentos.

---

## 1. Requisitos previos

- **Docker** + **Docker Compose** (`docker compose version`)
- **Git**, **curl**, **bash** y **Node.js** (usado por `seed-integracion.sh` para parsear los JWT reales de M1)
- RAM recomendada: ~5 GB libres (levanta 15 contenedores en simultáneo)

---

## 2. Estructura de carpetas necesaria

Para no mezclar los repos clonados dentro de `TPI-DS-2026-Testing`, armá una carpeta de trabajo aparte (por ejemplo `~/TPI-Integracion/`) con esta estructura exacta (porque `docker-compose.pruebas.yml` busca nuestro M9 en `../2026-08-TPI`):

```text
~/TPI-Integracion/
├── 2026-08-TPI/                  # Nuestro M9 (rama main)
└── Pruebas-Integracion/          # Copiá acá los 3 archivos de esta carpeta
    ├── docker-compose.pruebas.yml
    ├── Dockerfile.m5
    ├── seed-integracion.sh
    ├── 2026-TPI-M1/              # M1 — Keycloak real (ds-2026-realm con grupo-08 y m9-front)
    ├── 2026-01-TPI/              # M2 — Clientes (Grupo 1)
    ├── 2026-04-TPI/              # M5 — Solicitud y Despacho (Grupo 4)
    ├── 2026-06-TPI/              # M7 — Tarifas y Pagos (Grupo 6)
    ├── 2026-10-TPI/              # M8 — Notificaciones (Grupo 10)
    └── 2026-14-TPI/              # M4 — Ubicación y Disponibilidad (Grupo 14)
```

---

## 3. Paso a paso para clonar y preparar todo

```bash
# 1. Crear carpeta de trabajo
mkdir -p ~/TPI-Integracion/Pruebas-Integracion
cd ~/TPI-Integracion

# 2. Clonar nuestro M9 (rama main)
git clone https://github.com/FRRe-DS/2026-08-TPI.git

# 3. Copiar los 3 archivos desde TPI-DS-2026-Testing/Pruebas/ hacia Pruebas-Integracion/
# (Ajustar la ruta origen según dónde tengas clonado TPI-DS-2026-Testing)
cp /ruta/a/TPI-DS-2026-Testing/Pruebas/{docker-compose.pruebas.yml,Dockerfile.m5,seed-integracion.sh} ~/TPI-Integracion/Pruebas-Integracion/
chmod +x ~/TPI-Integracion/Pruebas-Integracion/seed-integracion.sh

# 4. Clonar los 6 módulos externos reales dentro de Pruebas-Integracion/
cd ~/TPI-Integracion/Pruebas-Integracion
git clone https://github.com/lucasbarbagallo/2026-TPI-M1.git  # M1 — Keycloak (ds-2026-realm)
git clone https://github.com/FRRe-DS/2026-01-TPI.git          # M2 — Clientes (Grupo 1)
git clone https://github.com/FRRe-DS/2026-04-TPI.git          # M5 — Despacho (Grupo 4)
git clone https://github.com/FRRe-DS/2026-06-TPI.git          # M7 — Tarifas (Grupo 6)
git clone https://github.com/FRRe-DS/2026-10-TPI.git          # M8 — Notificaciones (Grupo 10)
git clone https://github.com/FRRe-DS/2026-14-TPI.git          # M4 — Ubicación (Grupo 14, solo Redis)
```

> **Importante:** No clones los `2026-*-TPI` dentro del repositorio `TPI-DS-2026-Testing` para no ensuciarlo ni subir código de otros grupos por error.  
> Si ya los tenías clonados de antes, ejecutá `git pull` en `2026-08-TPI` y en cada uno de los 6 repositorios antes de levantar Docker.

---

## 4. Levantar los 7 módulos y cargar los datos iniciales

```bash
cd ~/TPI-Integracion/Pruebas-Integracion

# Compilar imágenes y levantar todo en segundo plano (la 1ra vez tarda ~3-5 min)
docker compose -f docker-compose.pruebas.yml up --build -d

# Verificar que todos los contenedores estén Up / healthy
docker compose -f docker-compose.pruebas.yml ps
```

Esperá ~20–30 segundos a que **Keycloak M1**, MySQL (M5) y Postgres (M7/M8/M9) terminen de inicializar, y corré el script de seed:

```bash
./seed-integracion.sh
```

El script verifica y configura todo automáticamente:
- **8/8 endpoints + Grafana en `HTTP 200`** (`M1 OIDC`, `M2`, `M4`, `M5`, `M7`, `M8`, `M9 :8089/health`, `M9 :5173/config` y `Grafana OTel :3005`).
- **Importa automáticamente el tablero de Grafana M9** (`observability/m9-dashboard.json` → `http://localhost:3005/d/m9-reservas-observabilidad`) conectando los 6 módulos de negocio por OpenTelemetry (`Prometheus`, `Tempo`, `Loki`).
- **Extiende la duración del login/tokens locales de Keycloak a 2 horas (`7200s`)** vía Admin API (`admin`/`admin`) para no tener que re-loguearse cada 5 minutos durante las pruebas.
- **Perfiles creados en M2**:
  - `cliente1` (`c1e00000-0000-4000-8000-000000000001`): **ACTIVO**
  - `cliente2` (`c1e00000-0000-4000-8000-000000000002`): **ACTIVO**
  - `cliente3` (`c1e00000-0000-4000-8000-000000000003`): **BLOQUEADO** en M2
- **Agenda M8 (`UserContact`) poblada** con `cliente1@ejemplo.test`, `cliente2@ejemplo.test` y `conductor1@ejemplo.test` para que Mailpit reciba los correos reales.
- **Reglas activas en M7** (`CARGAR_REGLAS_INICIALES=true` con `AUTH_DISABLED=false`): crea `auto` (cargo cancelación `800 ARS`) y `moto` (`500 ARS`) verificadas vía M2M `grupo-08`.
- **Archivo `TOKENS_DEMO.md` generado/sobrescrito automáticamente** en la misma carpeta con bloques individuales listos para copiar en **1 clic** (IDs de clientes/conductor, contraseñas para PKCE, los **7 tokens JWT RS256 reales de M1** y bloque `export` para `curl`; ejecutá `./seed-integracion.sh --print-tokens` si además los querés en stdout).

### Usuarios precargados en Keycloak M1 (`ds-2026-realm`)

Para probar el botón real **"Iniciar sesión con Keycloak (M1)"** desde **`http://localhost:5173/`**:

| Usuario | Contraseña | Rol | Estado en M2 |
| :--- | :--- | :---: | :---: |
| `cliente1` | `cliente1-contrasena-de-desarrollo` | `CLIENTE` | ACTIVO |
| `cliente2` | `cliente2-contrasena-de-desarrollo` | `CLIENTE` | ACTIVO |
| `cliente3` | `cliente3-contrasena-de-desarrollo` | `CLIENTE` | BLOQUEADO (`422`) |
| `operador1` | `operador1-contrasena-de-desarrollo` | `OPERADOR` | — |
| `conductor1` | `conductor1-contrasena-de-desarrollo` | `CONDUCTOR` | — |
| `cliente-operador1` | `cliente-operador1-contrasena-de-desarrollo` | `CLIENTE` + `OPERADOR` | *(sin perfil M2 hasta registrarlo)* |

---

## 5. Puertos y URLs disponibles

| Servicio | URL | Para qué sirve |
| :--- | :--- | :--- |
| **M9 — Frontend con Login M1 PKCE** | http://localhost:5173/ | **Usar este para loguearse con Keycloak M1** (`m9-front` habilita `:5173`) |
| **M9 — Frontend Clásico / API (G8)** | http://localhost:8089/ | Puerto estándar de la API M9 (callback M5, Consola QA con JWT manual) |
| **M9 — Swagger OpenAPI `0.2.0`** | http://localhost:8089/docs | Documentación interactiva de M9 |
| **Grafana LGTM (OTel)** | http://localhost:3005/d/m9-reservas-observabilidad | Tablero de métricas M9 + Explore **Tempo** (trazas distribuidas M2/M4/M5/M7/M8/M9) y **Loki** (`admin` / `admin`) |
| **M1 — Keycloak Real (`ds-2026-realm`)** | http://localhost:8080/admin | Consola admin (`admin` / `admin`) + emisor real OIDC/JWKS (`grupo-08`, `m9-front`) |
| **Mailpit (Bandeja de emails M8)** | http://localhost:8025/ | Ver en vivo los correos HTML reales enviados por M8-G10 |
| **RabbitMQ Management** | http://localhost:15672/ | Consola del broker (`guest` / `guest`, exchange `movilidad.eventos`) |
| **M2 — Clientes (Grupo 1)** | http://localhost:8082/docs | Swagger real de M2 (validación JWT real, Redis + Mongo) |
| **M4 — Ubicación (Grupo 14)** | http://localhost:8084/docs | Swagger real de M4 (Redis-only + geocodificación real) |
| **M5 — Despacho (Grupo 4)** | http://localhost:8085/health/ready | API real de M5 (`/api/v1/solicitudes/desde-reserva` + M2M `grupo-04`) |
| **M7 — Tarifas (Grupo 6)** | http://localhost:8087/docs | Swagger real de M7 (`AUTH_DISABLED=false` + `POST /api/v1/cargos-cancelacion`) |
| **M8 — Notificaciones (Grupo 10)** | http://localhost:8088/api/v1/health | API real de M8 (JWKS M1 real + RabbitMQ `movilidad.eventos` + SMTP Mailpit) |

---

## 6. Checklist rápido de pruebas en vivo (100% reales)

Abrí **http://localhost:5173/** para probar con login PKCE real de Keycloak M1 (o pegá los JWT en la **Consola QA**):

1. **Login real con Keycloak M1 (PKCE `S256`):**
   - Tocá **`Conectar sesión`** → **`Iniciar sesión con Keycloak (M1)`** e ingresá con `cliente1` / `cliente1-contrasena-de-desarrollo`.
   - **Esperado:** vuelve autenticado a `:5173/` con rol `CLIENTE` (`sub=c1e00000-...-000000000001`).
2. **Integración `M9 → M2 + M4 + M7 + M8` (coordenadas o dirección en texto):**
   - En `Vista Cliente`, seleccioná chip origen/destino (o ingresá una dirección como `"Plaza 25 de Mayo, Resistencia"` para probar `POST /api/v1/geocodificaciones` en M4), horario `+2 hs` y tocá **`Confirmar reserva`**.
   - **Esperado:** **`HTTP 201`**, estado `CONFIRMADA` y `tarifaEstimada: 1000 ARS` (calculada por M7 real con autenticación M2M `grupo-08`).
3. **Notificación real de M8 en Mailpit:**
   - Abrí **http://localhost:8025/** (Mailpit).
   - **Esperado:** aparece el correo HTML de confirmación enviado por M8-G10 a `cliente1@ejemplo.test`.
4. **Rechazo por cliente bloqueado en M2:**
   - Logueate como `cliente3` (o pegá su JWT en `Consola QA`) y probá crear una reserva.
   - **Esperado:** M2-G1 responde `BLOQUEADO` y M9 rechaza con **`HTTP 422`**.
5. **Activación real en M5 + Idempotencia (`RF-9.9` / `RNF-08`):**
   - Logueate como `operador1` (o pegá su JWT en `Consola QA`), seleccioná la reserva confirmada del paso 2 y apretá **`POST /activar`**.
   - **Esperado:** **`HTTP 200`** con `solicitudDespachoId` UUID real creado en MySQL de M5-G4; al repetir devuelve `HTTP 200` con **el mismo `solicitudDespachoId`**.
   - Bonus Anti-IDOR: si consultás esa reserva con `conductor1` **antes** de activarla da **`HTTP 403`**, y **después** de tener `solicitudDespachoId` da **`HTTP 200`**.
6. **Modificación + Cancelación en término (`SIN_CARGO`) + Cancelación tardía real en M7 (`CARGO_APLICADO: 800 ARS`):**
   - Creá una reserva a `+2 hs`, probá `PATCH` cambiando `AUTO` → `MOTO` (M7 recalcula a `600 ARS`) y luego cancelala → `SIN_CARGO`.
   - Creá otra reserva con horario **`+40 min`** (< 60 min de ventana gratuita) y cancelala → M9 invoca **`POST /api/v1/cargos-cancelacion`** real en M7-G6 y registra un cargo real de **`800 ARS`**.

---

## 7. Logs y apagado

```bash
# Ver logs de un servicio puntual si algo falla
docker compose -f docker-compose.pruebas.yml logs --tail=50 m9-backend
docker compose -f docker-compose.pruebas.yml logs --tail=50 m5-despacho
docker compose -f docker-compose.pruebas.yml logs --tail=50 m8-notificaciones

# Apagar los 15 contenedores y borrar volúmenes temporales de prueba
docker compose -f docker-compose.pruebas.yml down -v
```
