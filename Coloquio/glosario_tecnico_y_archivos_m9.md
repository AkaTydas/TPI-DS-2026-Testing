# Glosario Técnico Completo y Anatomía de Archivos — Módulo 9 (Grupo 8)

> **Para qué sirve este documento:** Si escuchás palabras como *RabbitMQ, Redis, JWKS, PKCE, Circuit Breaker, Idempotencia, Anti-IDOR, OCC o Zod* y no te acordás qué hacen o para qué carajo están en el proyecto, acá tenés la traducción **en criollo**, dónde están en el código de `2026-08-TPI` y cómo responder en 1 frase si te lo pregunta un profe. En la **Parte 2** está el mapa completo archivo por archivo del repositorio.

---

## Parte 1 — Glosario Técnico Completo (por bloques temáticos)

---

### Bloque A — Web, REST y Contratos

#### 1. API REST
- **En criollo:** Es un servidor web que en vez de devolver páginas lindas todo el tiempo, recibe pedidos (`GET`, `POST`, `PATCH`) con datos en JSON y devuelve respuestas JSON o códigos de estado HTTP para que otro programa (el navegador o un microservicio) trabaje con esos datos.
- **Para qué lo usamos en M9:** Para exponer todas las operaciones de reservas (`/reservas`, `/reservas/:id`, `/cancelar`, `/activar`, `/despacho`, `/historial`) además de `/health`, `/config` y `/docs`.
- **Dónde verlo en el código:** `src/app.ts`, `src/routes/reservationRoutes.ts`, `src/routes/healthRoutes.ts`.
- **Frase corta para el profe:** *"M9 expone una API REST sobre Express siguiendo el contrato OpenAPI `0.2.0` compartido bit a bit con el Grupo 9."*

#### 2. Endpoint
- **En criollo:** Es una URL + método HTTP específico (una puerta de entrada puntual de la API). Por ejemplo: `POST /reservas` es un endpoint, `GET /reservas/:id` es otro.
- **Para qué lo usamos en M9:** Cada caso de uso o requisito funcional (crear, listar, consultar, modificar, cancelar, activar, webhook, historial) tiene su endpoint propio.
- **Dónde verlo en el código:** `src/routes/reservationRoutes.ts` (8 endpoints de negocio), `src/routes/healthRoutes.ts` (`/health` y `/config`), `src/routes/docRoutes.ts` (`/docs` y `/openapi.yaml`).
- **Frase corta para el profe:** *"Cada endpoint define método HTTP, ruta, roles habilitados por `requireRoles` y controlador asignado."*

#### 3. HTTP Status Codes usados en M9
- **En criollo:** Los números de 3 dígitos que le dicen al que llamó si salió bien, si mandó fruta, si no tiene permiso o si chocó algo:
  - `200 OK`: salió bien una consulta, modificación, cancelación, activación o reenvío idempotente.
  - `201 Created`: se creó un recurso nuevo (`POST /reservas`) y viene acompañado del header `Location`.
  - `400 Bad Request`: datos mal formados (ej. UUID inválido, Zod falló, `PATCH {}` vacío, motivo < 3 chars).
  - `401 Unauthorized`: no mandaste JWT o la firma/expiración del token es inválida.
  - `403 Forbidden`: tu token es válido, pero tu rol o `sub` no tiene permiso (ej. `CONDUCTOR` intentando ver una reserva no activada, o `CLIENTE` intentando activar).
  - `404 Not Found`: la reserva no existe o la ruta no existe.
  - `409 Conflict`: choque de estado o idempotencia (ej. reutilizaste `claveIdempotencia` con otro destino, o querés cancelar/modificar algo ya activado/cancelado).
  - `422 Unprocessable Entity`: la sintaxis JSON está bien, pero viola una regla de negocio (ej. anticipación < 30 min o > 30 días, o zona fuera de cobertura M4).
  - `503 Service Unavailable`: un servicio obligatorio externo (M2, M4, M5, M7) está caído o su Circuit Breaker está abierto.
- **Dónde verlo en el código:** `src/controllers/reservationController.ts`, `src/services/reservationService.ts`, `src/services/anticipationValidator.ts`, `src/middlewares/errorHandler.ts`.
- **Frase corta para el profe:** *"Mapeamos cada regla de negocio y falla técnica a códigos HTTP semánticos y un body uniforme `{ codigo, mensaje, detalle }`."*

#### 4. Headers HTTP clave en M9
- **En criollo:** Metadatos que viajan arriba del paquete HTTP, fuera del JSON principal.
  - `Authorization: Bearer <jwt>`: lleva el token de identidad.
  - `Location: /reservas/{id}` (`DS-04`): avisa dónde consultar la reserva recién creada en un `201`.
  - `X-Request-Id`: UUID de trazabilidad por petición.
  - `Idempotency-Key`: clave única enviada hacia M5 para evitar despachos duplicados.
  - `X-Total-Count`, `X-Page`, `X-Page-Size`, `X-Total-Pages` (`DS-04`): metadata de paginación en `GET /reservas`.
  - `Strict-Transport-Security` (HSTS): le dice al navegador que hable siempre por HTTPS cuando hay proxy TLS.
- **Dónde verlo en el código:** `src/middlewares/requestId.ts`, `src/controllers/reservationController.ts` (L86, L129–L177), `src/clients/m5Client.ts`, `src/app.ts` (L25).
- **Frase corta para el profe:** *"Usamos headers estándar del consorcio (`Location`, paginación `DS-04`, `X-Request-Id` e `Idempotency-Key`) sin ensuciar los payloads JSON."*

#### 5. JSON (JavaScript Object Notation)
- **En criollo:** Formato liviano de texto con pares `"clave": "valor"` para mandar y recibir datos estructurados.
- **Para qué lo usamos en M9:** Todo request/response de la API, eventos en RabbitMQ (`movilidad.eventos`), valores serializados en Redis y logs estructurados (`logger.ts`).
- **Dónde verlo en el código:** `src/app.ts` (`express.json({ limit: '100kb' })`), `src/config/logger.ts`.
- **Frase corta para el profe:** *"Express parsea JSON con límite de 100 KB y `errorHandler` captura cualquier `SyntaxError` devolviendo `400`."*

#### 6. CORS (Cross-Origin Resource Sharing)
- **En criollo:** Permiso que el backend le da al navegador para aceptar llamadas desde otros dominios o puertos distintos al suyo.
- **Para qué lo usamos en M9:** Permitir que un frontend alojado en otro origen/puerto (controlado por `CORS_ORIGIN`) pueda consumir la API de M9.
- **Dónde verlo en el código:** `src/app.ts`, `src/config/env.ts`, `.env.example`.
- **Frase corta para el profe:** *"CORS está parametrizado por `CORS_ORIGIN` desde variables de entorno para adaptarlo de desarrollo local a producción."*

#### 7. OpenAPI 3.0.3 (Contrato `0.2.0`) y Swagger UI
- **En criollo:** `openapi.yaml` es el "plano oficial" escrito en YAML que describe todas las rutas, tipos de datos y respuestas de nuestra API. Swagger UI es la web interactiva generada automáticamente a partir de ese archivo.
- **Para qué lo usamos en M9:** Contrato unificado e intercambiable con el Grupo 9 y página interactiva en `GET /docs` para probar endpoints.
- **Dónde verlo en el código:** `openapi.yaml`, `src/routes/docRoutes.ts`.
- **Frase corta para el profe:** *"Exponemos `openapi.yaml` y Swagger UI en `/docs`, manteniendo exactamente el mismo contrato acordado con el otro Módulo 9."*

#### 8. Zod
- **En criollo:** Una librería de TypeScript que valida en tiempo de ejecución que el JSON que mandó el cliente tenga los campos, tipos y largos correctos (ej. que `motivo` tenga al menos 3 letras y `PATCH` no venga vacío `{}`).
- **Para qué lo usamos en M9:** Validar los bodies en los controladores antes de que lleguen al servicio.
- **Dónde verlo en el código:** `src/controllers/reservationController.ts` (`DireccionSchema` L22, `CrearReservaSchema` L37, `ModificarReservaSchema` L49, `CancelarReservaSchema` L62) y `src/middlewares/errorHandler.ts` (`ZodError` L14).
- **Frase corta para el profe:** *"Zod valida la estructura sintáctica del request en el controlador; si falla, `errorHandler` intercepta el `ZodError` y responde `400` uniforme."*

---

### Bloque B — Runtime y Arquitectura Backend

#### 9. Node.js y TypeScript
- **En criollo:** Node.js es el motor que ejecuta JavaScript en el servidor (v24 en Docker/CI). TypeScript es JavaScript con tipos estrictos que se chequean antes de ejecutar (`npm run build` compila de `src/` a `dist/`).
- **Para qué lo usamos en M9:** Todo el backend está tipado en TypeScript 5; el frontend (`public/app.js`) está en JS vanilla para correr directo en el navegador sin build.
- **Dónde verlo en el código:** `tsconfig.json`, `package.json`, `src/*`.
- **Frase corta para el profe:** *"Usamos Node.js con TypeScript compilado vía `tsc` a `dist/` para garantizar seguridad de tipos en tiempo de build."*

#### 10. Express.js
- **En criollo:** El framework minimalista de Node.js que escucha peticiones HTTP, encadena middlewares y rutea cada URL hacia su función.
- **Para qué lo usamos en M9:** Servidor HTTP de M9, montaje de `public/` como archivos estáticos y cadena de middlewares.
- **Dónde verlo en el código:** `src/app.ts`, `src/index.ts`.
- **Frase corta para el profe:** *"Express gestiona el pipeline HTTP: trazabilidad, CORS, auth, rutas y manejador global de errores."*

#### 11. Arquitectura en Capas
- **En criollo:** Ordenar el código en carpetas donde cada una tiene una sola responsabilidad y nadie salta capas porque sí:
  - `routes` → define URL y roles.
  - `controllers` → valida formato HTTP (Zod/UUID) y arma respuesta/status.
  - `services` → reglas de negocio, idempotencia, locks y orquestación.
  - `repositories` → consultas SQL puras contra PostgreSQL.
  - `clients` → llamadas HTTP salientes hacia otros módulos.
  - `middlewares` / `config` → seguridad, errores, BD, Redis y RabbitMQ.
- **Dónde verlo en el código:** Toda la estructura de `src/`.
- **Frase corta para el profe:** *"Separamos rutas, controladores, servicios, repositorios y clientes HTTP para desacoplar reglas de negocio del transporte y de la base de datos."*

#### 12. Middleware
- **En criollo:** Una función "aduana" que se ejecuta **antes** (o después, si es de error) del controlador. Por ejemplo: ponerle ID al request, verificar el token JWT o atrapar errores.
- **Dónde verlo en el código:** `src/middlewares/requestId.ts`, `src/middlewares/auth.ts`, `src/middlewares/errorHandler.ts`, `src/middlewares/notFoundHandler.ts`.
- **Frase corta para el profe:** *"Cada request atraviesa `requestIdMiddleware`, luego `authenticateToken` + `requireRoles` en rutas protegidas, y cualquier error cae al `errorHandler` final."*

#### 13. DTO vs Entidad / Fila de BD
- **En criollo:** En PostgreSQL las columnas se llaman `snake_case` (`cliente_id`, `fecha_hora`, `tarifa_estimada`), mientras que nuestra API JSON responde un **DTO** (*Data Transfer Object*) en `camelCase` (`clienteId`, `fechaHora`, `tarifaEstimada`).
- **Para qué lo usamos en M9:** Mapear limpiamente las filas SQL a objetos tipados `ReservaDTO` / `HistorialEventoDTO`.
- **Dónde verlo en el código:** `src/types/reservation.ts`, `src/repositories/reservationRepository.ts`, `src/repositories/historyRepository.ts`.
- **Frase corta para el profe:** *"Los repositorios mapean las columnas relacionales `snake_case` hacia `ReservaDTO` para desacoplar el esquema interno de la API pública."*

---

### Bloque C — Seguridad e Identidad (M1 Keycloak)

#### 14. Autenticación vs Autorización
- **En criollo:** **Autenticación** es *"¿quién sos?"* (validar el token JWT → si falla es `401`). **Autorización** es *"¿tenés permiso para hacer esto?"* (validar roles o dueño del recurso → si falla es `403`).
- **Dónde verlo en el código:** `src/middlewares/auth.ts` (`authenticateToken` L60 vs `requireRoles` L192) y anti-IDOR en `src/services/reservationService.ts`.
- **Frase corta para el profe:** *"`authenticateToken` autentica el JWT con Keycloak (`401`); `requireRoles` y las reglas del servicio autorizan la operación (`403`)."*

#### 15. JWT (JSON Web Token)
- **En criollo:** Una credencial firmada digitalmente compuesta por 3 partes separadas por puntos (`header.payload.signature`). Adentro viajan datos como `sub` (ID del usuario), `exp` (cuándo vence), `iss` (quién lo emitió) y sus roles.
- **Para qué lo usamos en M9:** Todos los endpoints de `/reservas` exigen un JWT válido en `Authorization: Bearer <token>`.
- **Dónde verlo en el código:** `src/middlewares/auth.ts`, `public/app.js` (decodifica payload para mostrar `sub` y roles en `#modalSession`), `k6/jwks-mock.js`.
- **Frase corta para el profe:** *"El token es stateless: validamos su firma criptográfica, issuer y expiración sin consultar sesiones en base de datos."*

#### 16. Firma Asimétrica `RS256` vs Simétrica `HS256` y JWKS
- **En criollo:** Con `HS256` todos comparten la misma contraseña secreta. Con **`RS256`**, solo Keycloak tiene la **clave privada** para firmar tokens, y publica su **clave pública** en una URL estándar llamada **JWKS** (`/certs`). M9 descarga esa clave pública (identificada por el `kid` del token) usando `jwks-rsa` y verifica la firma.
- **Dónde verlo en el código:** `src/middlewares/auth.ts` (`jwksClient` L9, verificación `kid` L91).
- **Frase corta para el profe:** *"Validamos tokens `RS256` vía JWKS de Keycloak (`jwks-rsa`), eliminando secretos simétricos compartidos entre servicios."*

#### 17. Keycloak (M1), Realm, Client y Roles
- **En criollo:** Keycloak es el servidor de identidad del consorcio (M1). Un **Realm** es el espacio aislado del sistema (`ds-2026-realm`); un **Client** es una aplicación registrada dentro de ese realm (`grupo-08` para el backend M2M, `m9-front` para el navegador).
- **Dónde verlo en el código:** `src/config/env.ts`, `src/middlewares/auth.ts` (`extractAndNormalizeRoles` L25), `.env.example`.
- **Frase corta para el profe:** *"Normalizamos roles desde `roles`, `realm_access.roles` y `resource_access[client].roles` para ser compatibles con distintos clientes de Keycloak."*

#### 18. RBAC y Principio de Mínimo Privilegio
- **En criollo:** Control de acceso basado en roles (*Role-Based Access Control*) dando a cada actor **solo** lo mínimo que necesita:
  - `CLIENTE`: crea, lista, ve, modifica, cancela e inspecciona historial de **sus** propias reservas.
  - `CONDUCTOR`: solo puede leer `GET /reservas/:id` y **únicamente si ya fue activada**.
  - `OPERADOR`: gestiona y puede activar manualmente hacia M5.
  - `SERVICIO` y cuentas técnicas (`reservas-be`, `solicitud-be`, `clientes-be`): endpoints M2M acotados (por ejemplo `clientes-be` NO puede activar ni mandar webhooks en `/despacho`).
- **Dónde verlo en el código:** `src/routes/reservationRoutes.ts`, `src/middlewares/auth.ts` (`SERVICE_ROLES` L139, `requireRoles` L192).
- **Frase corta para el profe:** *"Cada ruta declara exactamente qué roles humanos y qué service accounts `*-be` acepta según mínimo privilegio."*

#### 19. Anti-IDOR (Insecure Direct Object Reference)
- **En criollo:** Evitar la clásica vulnerabilidad donde alguien cambia un UUID en la URL (`GET /reservas/otro-id`) o el `clienteId` en el body y lee o cancela un viaje de otra persona.
- **Para qué lo usamos en M9:** Si el token es `CLIENTE`, el servicio exige `user.sub === reserva.clienteId`. Si es `CONDUCTOR`, exige que la reserva esté `ACTIVADA` o tenga `solicitudDespachoId` (si no → `403`).
- **Dónde verlo en el código:** `src/services/reservationService.ts` (`crearReserva` L80, `listarPorCliente` L273, `obtenerPorId` L322, `modificarReserva` L370, `cancelarReserva` L609, `consultarHistorial` L726).
- **Frase corta para el profe:** *"Además de validar el rol en ruta, verificamos propiedad por `sub` en el servicio y bloqueamos al `CONDUCTOR` con `403` hasta la activación."*

#### 20. OAuth2 `client_credentials` (M2M — Machine to Machine)
- **En criollo:** Cuando nuestro Scheduler automático (sin ningún usuario humano logueado) o nuestro backend necesita hablar con M2/M4/M5/M7/M8, M9 se autentica **como máquina** contra Keycloak enviando `client_id` + `client_secret` y obtiene un token de servicio cacheado en memoria.
- **Dónde verlo en el código:** `src/clients/serviceToken.ts` (`getServiceToken` L41, `clearServiceTokenCache` L14).
- **Frase corta para el profe:** *"Para tráfico backend-to-backend usamos `client_credentials` en `serviceToken.ts` con caché en memoria del access token."*

#### 21. OIDC Authorization Code + PKCE (`S256`)
- **En criollo:** Forma moderna y segura de loguear usuarios desde el navegador en Keycloak sin guardar `client_secret` en el frontend. El navegador inventa un secreto temporal (`code_verifier`), envía su hash SHA-256 (`code_challenge`) al pedir login, Keycloak devuelve un `code` en la URL, y el frontend demuestra que es él enviando el `code_verifier` original para canjearlo por el JWT.
- **Dónde verlo en el código:** `src/controllers/healthController.ts` (`GET /config` L39), `public/app.js` (`loadPublicOidcConfig`, `startKeycloakPkceLogin`, `handleKeycloakCallbackIfPresent`).
- **Frase corta para el profe:** *"El frontend consulta `GET /config` y ejecuta Authorization Code + PKCE `S256` con Web Crypto API para autenticarse contra Keycloak sin secretos expuestos."*

#### 22. `trust proxy` y HSTS (`Strict-Transport-Security`)
- **En criollo:** En la nube (Render/Railway/Nginx/Cloudflare), el usuario llega por HTTPS al proxy, y el proxy le pasa HTTP común a nuestro contenedor. `trust proxy` hace que Express lea `X-Forwarded-Proto` para saber que originalmente vino por HTTPS, y entonces responde HSTS obligando al navegador a usar siempre HTTPS.
- **Dónde verlo en el código:** `src/app.ts` (`app.set('trust proxy', 1)` y middleware condicional en L25).
- **Frase corta para el profe:** *"Habilitamos `trust proxy` y emitimos HSTS cuando `req.secure` o `x-forwarded-proto` indican HTTPS, preparando el servicio para reverse proxies cloud."*

---

### Bloque D — Persistencia y Base de Datos

#### 23. PostgreSQL y `pg.Pool`
- **En criollo:** Nuestra base de datos relacional propia (`m9_reservas`). En vez de abrir y cerrar una conexión TCP en cada consulta, mantenemos un **Pool** de conexiones reutilizables en Node.
- **Dónde verlo en el código:** `src/config/database.ts` (`pool` L92, `db` L122), `sql/01_init_schema.sql`.
- **Frase corta para el profe:** *"Persistimos en PostgreSQL 16 propio mediante `pg.Pool` con esquema inicializado por `sql/01_init_schema.sql`."*

#### 24. SQL Parametrizado (`$1, $2...`)
- **En criollo:** Nunca concatenar strings del usuario dentro de una query SQL; siempre pasar placeholders `$1, $2` separados de los valores. Esto vuelve imposible la **Inyección SQL**.
- **Dónde verlo en el código:** `src/repositories/reservationRepository.ts`, `src/repositories/idempotencyRepository.ts`, `src/repositories/historyRepository.ts`.
- **Frase corta para el profe:** *"Todas las sentencias en `pg` utilizan parámetros posicionales `$1..$n` para prevenir SQL Injection."*

#### 25. `UPDATE` Condicional / Control de Concurrencia Optimista (OCC)
- **En criollo:** En vez de hacer `UPDATE reservas SET estado = 'CANCELADA' WHERE id = $1`, hacemos `UPDATE reservas SET estado = 'CANCELADA' WHERE id = $1 AND estado IN ('PENDIENTE', 'CONFIRMADA') AND solicitud_despacho_id IS NULL`. Si otra petición ganó justo antes, SQL actualiza `0` filas y nadie pisa datos ajenos.
- **Dónde verlo en el código:** `src/repositories/reservationRepository.ts` (`actualizarCondicional` L226, `marcarRecordatorioEnviado` L367).
- **Frase corta para el profe:** *"Usamos `UPDATE` condicional en SQL como segunda línea de defensa atómica después del lock en Redis."*

#### 26. Índices SQL (`CREATE INDEX`)
- **En criollo:** Estructuras auxiliares en la tabla (como el índice de un libro) para que buscar por `cliente_id`, `estado`, `fecha_hora` o recordatorios pendientes sea instantáneo sin leer toda la tabla.
- **Dónde verlo en el código:** `sql/01_init_schema.sql` (L61–L65, L79–L80, L91: incluye índice compuesto `idx_reservas_recordatorio`).
- **Frase corta para el profe:** *"Definimos índices específicos sobre `cliente_id`, `estado`, `fecha_hora` y recordatorios pendientes para acelerar listados y ciclos del scheduler."*

#### 27. Auditoría Inmutable (*Append-only*)
- **En criollo:** Una tabla donde solo se **agregan** filas (`INSERT`) y nunca se borran ni se editan (`UPDATE`/`DELETE`). Sirve para reconstruir toda la historia de una reserva: quién la creó, qué cambió en cada `PATCH` (`valorAnterior` vs `valorNuevo`), cuándo se activó o por qué se canceló.
- **Dónde verlo en el código:** `src/repositories/historyRepository.ts` (`registrar` L14, `listarPorReserva` L58), `sql/01_init_schema.sql` (`historial_reservas` L68).
- **Frase corta para el profe:** *"`HistoryRepository` implementa una bitácora append-only en `historial_reservas` con actor, motivo, `valor_anterior` y `valor_nuevo` (`RF-9.12`)."*

#### 28. `DB_SSL` / `sslmode=require` (Postgres en la Nube)
- **En criollo:** Bases gestionadas en la nube (Supabase, Neon, Render, RDS) exigen conexión cifrada TLS. Con la variable `DB_SSL=true` (o `?sslmode=require` en `DATABASE_URL`) y `connectionTimeoutMillis` de 5s en producción, M9 se conecta a la nube sin cambiar código.
- **Dónde verlo en el código:** `src/config/env.ts`, `src/config/database.ts` (L92–L110), `.env.example`.
- **Frase corta para el profe:** *"Soportamos PostgreSQL gestionado en la nube activando TLS vía `DB_SSL=true` o `sslmode=require` y timeout extendido de 5 segundos."*

---

### Bloque E — Caché y Concurrencia Distribuida

#### 29. Redis (`ioredis`)
- **En criollo:** Una base de datos ultrarrápida en memoria RAM compartida por todas las instancias del backend. No reemplaza a PostgreSQL como fuente de verdad, sino que guarda datos temporales (**caché**) y **candados (locks)**.
- **Dónde verlo en el código:** `src/config/redis.ts` (`RedisManager`, `redisClient`).
- **Frase corta para el profe:** *"Redis cumple dos roles en M9: caché efímero con TTL (RNF-11) y locks distribuidos atómicos entre réplicas (RNF-08/RNF-09)."*

#### 30. Patrón Cache-Aside + TTL + Invalidación (`del`)
- **En criollo:** Antes de ir a buscar algo lento (M7 o PostgreSQL), preguntamos a Redis (`get`). Si está (**hit**), lo devolvemos directo; si no está (**miss**), lo calculamos/consultamos, lo guardamos en Redis con vencimiento automático (**TTL**: 600s en tarifas M7, 60s en detalle `GET /reservas/:id`), y si modificamos/cancelamos/activamos la reserva lo borramos inmediatamente (`del`) para que nadie lea un dato viejo.
- **Dónde verlo en el código:** `src/clients/m7Client.ts` (L85), `src/services/reservationService.ts` (`obtenerPorId` L293/L302), `src/config/redis.ts` (L66, L84, L103).
- **Frase corta para el profe:** *"Aplicamos Cache-Aside con TTL de 10 minutos para cotizaciones M7 y 60 segundos para lecturas por ID, invalidando en cada escritura."*

#### 31. Race Condition / TOCTOU
- **En criollo:** *Time-of-Check to Time-of-Use*. Pasa cuando dos peticiones llegan al mismo milisegundo (ej. el usuario aprieta "Cancelar" dos veces seguidas, o dos contenedores corren el Scheduler a la vez): ambas leen que la reserva está `CONFIRMADA` y ambas intentan cobrar o despachar.
- **Para qué lo usamos en M9:** Lo prevenimos combinando locks distribuidos en Redis + `actualizarCondicional` en PostgreSQL.
- **Dónde verlo en el código:** `src/services/reservationService.ts` (L173, L349, L588), `src/services/activationService.ts` (L46), `tests/integration/concurrencyAndSecurity.test.ts`.
- **Frase corta para el profe:** *"Prevenimos carreras TOCTOU serializando escrituras críticas por reserva mediante Redis `acquireLock` y validando estado en el `WHERE` SQL."*

#### 32. Lock Distribuido (`SET NX EX`) y Script Lua (`releaseLock`)
- **En criollo:** Para tomar el candado de la reserva X, Redis ejecuta `SET key token NX EX ttl` (**NX** = solo si no existe, **EX** = expira solo en `ttl` segundos por si el servidor se cuelga). Al terminar, ejecutamos un pequeño script **Lua** atómico dentro de Redis que dice: *"borrá este candado únicamente si el `token` adentro es el mío"* (para no soltar el candado que ya venció y tomó otro).
- **Dónde verlo en el código:** `src/config/redis.ts` (`acquireLock` L118, `releaseLock` L141).
- **Frase corta para el profe:** *"`acquireLock` usa `SET NX EX` con expiración de seguridad y `releaseLock` libera atómicamente vía Lua validando ownership del token."*

---

### Bloque F — Mensajería Asíncrona y Procesos de Fondo

#### 33. RabbitMQ (`amqplib`), Exchange `topic` y Routing Keys
- **En criollo:** RabbitMQ es un "correo interno" de mensajes entre microservicios. M9 no llama síncronamente y se queda esperando que M8 envíe un mail/push; M9 tira el evento al **exchange** tipo **`topic`** llamado **`movilidad.eventos`** (con `appId: 'M9'`, configurable por `RABBITMQ_EXCHANGE`) y una etiqueta (**routing key** como `reserva.creada`, `reserva.confirmada`, `reserva.modificada`, `reserva.recordatorio`, `reserva.cancelada`, `reserva.activada`, `reserva.vencida`), con un `evento_id` UUID y persistencia en disco, y sigue trabajando tranquilo.
- **Dónde verlo en el código:** `src/config/rabbitmq.ts` (`RabbitMQManager.publishEvent` L87, `ensureConnected` L16), `src/clients/m8Client.ts` (L91).
- **Frase corta para el profe:** *"Publicamos eventos persistentes con `evento_id` UUID y `appId: 'M9'` al topic exchange `movilidad.eventos`, desacoplando a M9 de caídas o lentitud en M8."*

#### 34. Scheduler (`ReservationScheduler`)
- **En criollo:** Un reloj interno que corre cada `SCHEDULER_INTERVAL_MS` (30s por defecto fuera de entorno `test`) y revisa tres cosas automáticamente:
  1. Reservas cuya hora ya pasó y nunca fueron activadas → pasa a `VENCIDA` (`RF-9.11`).
  2. Reservas a ~60 min de iniciar sin recordatorio enviado → manda 1 solo aviso a M8 (`RF-9.8`).
  3. Reservas a ~20 min de iniciar sin despacho → las activa hacia M5 (`RF-9.9`).
- **Dónde verlo en el código:** `src/services/schedulerService.ts` (`procesarVencimientos` L56, `procesarRecordatorios` L121, `ejecutarCiclo` L185), arrancado desde `src/index.ts` (L29).
- **Frase corta para el profe:** *"El scheduler automatiza vencimientos, recordatorios de envío único y activación temprana hacia M5 usando locks e índices SQL dedicados."*

---

### Bloque G — Integración, Resiliencia y Consistencia

#### 35. Idempotencia
- **En criollo:** Que repetir exactamente la misma operación (por un reintento de red, un doble clic o un webhook repetido) produzca el mismo resultado final sin duplicar viajes, cargos ni notificaciones.
- **Cómo la implementamos en 3 puntos de M9:**
  1. `POST /reservas`: `claveIdempotencia` + tabla `registro_idempotencia` (mismo payload → `200`; distinto payload → `409`).
  2. `POST /reservas/:id/activar` → M5: enviamos header `Idempotency-Key` a M5.
  3. `POST /reservas/:id/despacho` (webhook) y Scheduler: chequeo de estado previo + `actualizarCondicional` + `WHERE recordatorio_enviado_en IS NULL`.
- **Dónde verlo en el código:** `src/repositories/idempotencyRepository.ts`, `src/services/reservationService.ts` (L90–L200), `src/clients/m5Client.ts`, `src/services/activationService.ts` (L158).

#### 36. Circuit Breaker (`opossum`), Timeout (`AbortController`) y Backoff Exponencial
- **En criollo:**
  - **Timeout (`AbortController`):** Si M2/M4/M5/M7 tarda más del límite, cortamos la llamada para no acumular requests colgados.
  - **Backoff exponencial:** Si hubo un hipo momentáneo de red o `5xx`, reintentamos esperando cada vez un poquito más; si fue `4xx` (error de datos), NO reintentamos.
  - **Circuit Breaker (`opossum`):** Igual que una llave térmica eléctrica: si un módulo vecino empieza a fallar seguido, el circuito se **Abre** y por unos segundos respondemos `503` al instante sin seguir pegándole al servicio caído; luego pasa a **Semi-abierto** para probar una sola llamada de recuperación.
- **Dónde verlo en el código:** `src/clients/httpClient.ts` (`HttpClient.request` L31, `executeRequest` L89, `AbortController` L153).
- **Frase corta para el profe:** *"Combinamos timeouts con `AbortController`, backoff exponencial ante transitorios y Circuit Breakers `opossum` independientes por servicio externo."*

#### 37. Webhook / Callback Idempotente y Máquina de Estados
- **En criollo:** Cuando M9 pide un móvil a M5, no se queda esperando eternamente; M5 después nos avisa el resultado llamando a nuestro endpoint `POST /reservas/:id/despacho` (**webhook**). Nuestra **máquina de estados** controla las transiciones legales (`PENDIENTE`/`CONFIRMADA` → `ACTIVADA`, `CANCELADA` o `VENCIDA`) sin permitir saltos inválidos.
- **Dónde verlo en el código:** `src/controllers/activationController.ts` (L29), `src/services/activationService.ts` (`procesarWebhookDespacho` L158).
- **Frase corta para el profe:** *"`procesarWebhookDespacho` modela una máquina de estados estricta e idempotente para transicionar de `CONFIRMADA` a `ACTIVADA` o `VENCIDA`."*

#### 38. Tolerancia `409` / `422` en M7 (Intercambiabilidad)
- **En criollo:** En las pruebas con el M7 real de otro grupo, si cancelamos una reserva y M7 responde `409` (cargo ya aplicado) o `422` (sin cargo), antes tiraba error y frenaba la cancelación. Ahora `M7Client.procesarCancelacion` los interpreta sin bloquear, cerrando la cancelación con `cargo_aplicado: 0`.
- **Dónde verlo en el código:** `src/clients/m7Client.ts` (L196 y L205) y `tests/unit/m7Client.test.ts`.
- **Frase corta para el profe:** *"En `M7Client.procesarCancelacion` manejamos `409` y `422` como respuestas controladas no bloqueantes para asegurar intercambiabilidad con otros M7 del consorcio."*

---

### Bloque H — Observabilidad, Infraestructura y Testing

#### 39. OpenTelemetry (OTLP) + Logger JSON + Grafana LGTM
- **En criollo:** Instrumentación estándar de la industria para emitir **trazas**, **métricas** (5 métricas de negocio de M9 en `metrics.ts`) y **logs JSON** correlacionados hacia un colector OTLP (`docker-compose.otel.yml` / `docker-compose.integrado.yml` con Grafana en puerto `3005`).
- **Dónde verlo en el código:** `src/telemetry/sdk.ts`, `src/telemetry/metrics.ts`, `src/config/logger.ts`, `observability/m9-dashboard.json`.

#### 40. Healthcheck Profundo (`GET /health`)
- **En criollo:** Endpoint de diagnóstico que chequea si PostgreSQL, Redis y RabbitMQ están conectados (y si RabbitMQ estaba caído intenta reconectar con `ensureConnected()`). Lo usan tanto Docker (`healthcheck`) como la UI para mostrar el semáforo de estado.
- **Dónde verlo en el código:** `src/controllers/healthController.ts` (`healthCheck` L7), `src/config/rabbitmq.ts` (`ensureConnected` L16).

#### 41. Docker, Dockerfile y Docker Compose
- **En criollo:** Empaquetar nuestra app (`Dockerfile`) y levantar en un solo comando toda la infraestructura coordinada (`docker-compose.yml` para PostgreSQL + Redis + RabbitMQ + M9, o `docker-compose.integrado.yml` con M2/M7 reales y Grafana). Los datos de Postgres sobreviven reinicios gracias al volumen `pgdata`.
- **Dónde verlo en el código:** `Dockerfile`, `docker-compose.yml`, `docker-compose.integrado.yml`.

#### 42. Unitarios vs Integración (Jest + Supertest) vs E2E (Playwright) vs Carga (k6)
- **Unitarios (`tests/unit/*`):** Prueban una pieza aislada con mocks rápidos (ej. `anticipationValidator.test.ts`, `httpClient.test.ts`, `m7Client.test.ts`).
- **Integración (`tests/integration/*`):** Levantan Express completo con Supertest y prueban flujos enteros con concurrencia, locks y seguridad (total Jest: **16 suites / 128 tests**).
- **E2E (`tests/e2e/reservas.spec.ts`):** Abren un navegador Chromium real con Playwright contra `e2e-server.ts` y hacen clic en botones reales (**5/5 specs** pasando).
- **Carga (`k6/reservas-load.js`):** Simulan cientos de usuarios concurrentes pegándole a la API para medir latencia y errores bajo presión.

---

## Parte 2 — Anatomía Completa del Repositorio (`2026-08-TPI`)

Si un profe te dice *"¿qué es ese archivo?"* o *"¿dónde busco X?"*, usá esta tabla completa:

### 1. Carpeta raíz (`/`)

| Archivo | Qué es / Qué contiene |
| :--- | :--- |
| `package.json` / `package-lock.json` | Dependencias (`express`, `pg`, `ioredis`, `amqplib`, `opossum`, `jwks-rsa`, `zod`, `@opentelemetry/*`, `@playwright/test`, `jest`) y scripts (`build`, `dev`, `start`, `test`, `test:e2e`). |
| `tsconfig.json` | Configuración del compilador TypeScript (`src/` → `dist/`). |
| `jest.config.js` / `tests/tsconfig.json` | Configuración del runner de tests Jest + ts-jest. |
| `playwright.config.ts` | Configuración de Playwright para correr `tests/e2e/` en Chromium. |
| `openapi.yaml` | Contrato REST OpenAPI 3.0.3 (`v0.2.0`) idéntico bit a bit entre Grupo 8 y Grupo 9. |
| `Dockerfile` | Receta para construir la imagen Docker de producción de M9 (`node dist/index.js`). |
| `docker-compose.yml` | Stack local completo de M9: `db` (`m9-postgres`:5432), `redis` (`m9-redis`:6379), `rabbitmq` (`m9-rabbitmq`:5672/15672) y `m9-reservas` (`m9-backend`:8089). |
| `docker-compose.integrado.yml` | Stack de integración consorcio: `otel-lgtm` (Grafana :3005), Postgres, Redis, RabbitMQ, `jwks-mock` (:8080), **M2 real + MongoDB** (:8082), **M7 real + MySQL** (:8087), proxy/mocks M4/M5/M8 y M9. |
| `docker-compose.otel.yml` | Stack liviano para probar OpenTelemetry + Grafana LGTM en `:3005`. |
| `docker-compose.k6.yml` | Stack para correr pruebas de carga `k6` en Docker. |
| `.env.example` / `.env` | Plantilla y variables locales de puertos, BD (`DB_SSL`), Redis, RabbitMQ, Keycloak (`KEYCLOAK_PUBLIC_URL`, `KEYCLOAK_FRONT_CLIENT_ID`) y URLs M2..M8. |
| `.gitignore` | Ignora `node_modules`, `.env`, `dist`, artefactos de build/test. |
| `README.md` / `bitacora.md` | Documentación principal del proyecto (actualizada a TP3) y bitácora DevOps de 5.º año. |

### 2. Núcleo `src/`

#### Arranque y App
| Archivo | Qué hace |
| :--- | :--- |
| `src/index.ts` | Arranca SDK OpenTelemetry, inicializa BD (`db.initDb()`), conecta RabbitMQ sin bloquear arranque, levanta Express en `PORT`, inicia `ReservationScheduler` (si no es `test`) y configura `gracefulShutdown` ante `SIGINT`/`SIGTERM`. |
| `src/app.ts` | Construye la instancia Express (`createApp`): `trust proxy`, seguridad HTTP + HSTS condicional, CORS, `express.json({ limit: '100kb' })`, `requestIdMiddleware`, estáticos `public/` en `/`, rutas `/health`, `/config`, `/docs`, `/reservas`, `notFoundHandler` y `errorHandler`. |

#### `src/config/` — Infraestructura y Entorno
| Archivo | Qué hace |
| :--- | :--- |
| `src/config/env.ts` | Lee y tipa todas las env vars (`config.database.ssl`, `config.keycloak.publicUrl`, `frontClientId`, ventanas de anticipación, URLs M2..M8). |
| `src/config/database.ts` | Configura `pg.Pool` (con `DB_SSL` / `sslmode=require` y timeout 5000ms), ejecuta consultas (`db`), inicializa esquema y traduce errores PG (`22P02`, `23505`) en `mapDatabaseError`. |
| `src/config/redis.ts` | `RedisManager`: conexión `ioredis`, `get`, `set` con TTL, `del`, `acquireLock` (`SET NX EX`) y `releaseLock` (script Lua atómico). |
| `src/config/rabbitmq.ts` | `RabbitMQManager`: conexión AMQP, `ensureConnected()` (cooldown 3000ms desde `/health`) y `publishEvent` (`appId: 'M9'`) al topic exchange `movilidad.eventos`. |
| `src/config/logger.ts` | Logger estructurado JSON con niveles (`info`, `warn`, `error`) silencioso en `test` salvo errores. |

#### `src/middlewares/` — Aduanas de Petición
| Archivo | Qué hace |
| :--- | :--- |
| `src/middlewares/requestId.ts` | Lee o crea `X-Request-Id` UUID y lo adjunta al response y al span OpenTelemetry. |
| `src/middlewares/auth.ts` | `jwksClient`, `authenticateToken` (RS256 vía JWKS), `extractAndNormalizeRoles` y `requireRoles` (RBAC + mínimo privilegio `SERVICE_ROLES`). |
| `src/middlewares/errorHandler.ts` | Convierte `ZodError`, `SyntaxError` y `AppError` en JSON uniforme `{ codigo, mensaje, detalle }`. |
| `src/middlewares/notFoundHandler.ts` | Emite `AppError` `404` cuando una ruta no existe. |

#### `src/routes/` y `src/controllers/` — Puertas HTTP y Validación
| Archivo | Qué hace |
| :--- | :--- |
| `src/routes/healthRoutes.ts` | Define `GET /health` y `GET /config`. |
| `src/controllers/healthController.ts` | `healthCheck` (PG + Redis + reconexión RabbitMQ) y `publicConfig` (datos públicos OIDC para frontend). |
| `src/routes/docRoutes.ts` | Sirve Swagger UI en `GET /docs` y contrato crudo en `GET /openapi.yaml`. |
| `src/routes/reservationRoutes.ts` | Monta las 8 rutas de `/reservas` con `authenticateToken` y `requireRoles`. |
| `src/controllers/reservationController.ts` | Schemas Zod (`DireccionSchema`, `UbicacionEntradaSchema`, `CrearReservaSchema`, `ModificarReservaSchema`, `CancelarReservaSchema`), `assertValidUuid`, `Location` en `201` y headers `DS-04`. |
| `src/controllers/activationController.ts` | Controladores de `POST /reservas/:id/activar` y webhook `POST /reservas/:id/despacho`. |

#### `src/services/` — Reglas de Negocio
| Archivo | Qué hace |
| :--- | :--- |
| `src/services/anticipationValidator.ts` | Valida fecha ISO 8601, timezone IANA y ventana 30 min – 30 días. |
| `src/services/reservationService.ts` | CRUD + ciclo completo (`crearReserva`, `listarPorCliente`, `obtenerPorId`, `modificarReserva`, `cancelarReserva`, `consultarHistorial`), `resolverUbicacion`, anti-IDOR, idempotencia y locks Redis. |
| `src/services/activationService.ts` | `activarReserva` (lock Redis + M5 `Idempotency-Key`) y `procesarWebhookDespacho` (valida `solicitud_id` `409 CONFLICTO` + máquina de estados idempotente `CONFIRMADA -> ACTIVADA/VENCIDA`). |
| `src/services/schedulerService.ts` | `ReservationScheduler`: `procesarVencimientos` (`RF-9.11`), `procesarRecordatorios` (`RF-9.8`), auto-activación (`RF-9.9`) en `ejecutarCiclo`. |

#### `src/repositories/` — Acceso a PostgreSQL
| Archivo | Qué hace |
| :--- | :--- |
| `src/repositories/reservationRepository.ts` | CRUD SQL parametrizado, `actualizarCondicional` y consultas del scheduler (`obtenerPendientesDeActivacion`, `obtenerPendientesDeRecordatorio`, `marcarRecordatorioEnviado`, `obtenerVencidasParaExpirar`). |
| `src/repositories/idempotencyRepository.ts` | Guarda y consulta respuestas en `registro_idempotencia`. |
| `src/repositories/historyRepository.ts` | Inserta y lista auditoría inmutable en `historial_reservas`. |

#### `src/clients/` — Comunicación Externa
| Archivo | Qué hace |
| :--- | :--- |
| `src/clients/httpClient.ts` | Motor HTTP común con Circuit Breaker `opossum`, timeout `AbortController` y backoff exponencial. |
| `src/clients/serviceToken.ts` | Obtiene y cachea JWT M2M de Keycloak vía `client_credentials`. |
| `src/clients/m2Client.ts` | Consulta estado de cuenta en M2 (`ACTIVO`/`BLOQUEADO`; `404`/`400` → `422 CLIENTE_INEXISTENTE`). |
| `src/clients/m4Client.ts` | Geocodifica texto (`POST /api/v1/geocodificaciones`), valida cobertura y estima distancia/ETA (`[400,422,429]` → `SOLICITUD_RECHAZADA_POR_M4`). |
| `src/clients/m5Client.ts` | Envía activación con `Idempotency-Key` hacia M5 Despacho (`409`/`422`/`400` negocio vs `401`/`403`/`404` → `503`). |
| `src/clients/m7Client.ts` | Cotiza tarifa con caché Redis (TTL 10 min) y procesa cancelación tardía tolerando `409`/`422`. |
| `src/clients/m8Client.ts` | Publica eventos en RabbitMQ (`movilidad.eventos`, `appId: 'M9'`) y mantiene fallback HTTP a M8. |

#### `src/types/` y `src/telemetry/`
| Archivo | Qué hace |
| :--- | :--- |
| `src/types/auth.ts` | Tipos TypeScript de `JwtUserPayload`, `UserRole`, `RolActorHistorial`. |
| `src/types/problem.ts` | Clase `AppError` y estructura `ProblemDetails`. |
| `src/types/reservation.ts` | Tipos/DTOs de reserva, direcciones, estados e historial. |
| `src/telemetry/sdk.ts` / `src/telemetry/metrics.ts` | Configuración OpenTelemetry OTLP y los 5 contadores/histogramas de negocio (`reservasCreadasCounter`, `reservasActivacionesCounter`, `reservasActivacionDuracionHistogram`, `reservasCancelacionesCounter`, `reservasModificacionesCounter`). |

### 3. Base de Datos, Frontend, Testing, k6 y DevOps

| Carpeta / Archivo | Qué contiene |
| :--- | :--- |
| `sql/01_init_schema.sql` | Script DDL idempotente (`CREATE TABLE IF NOT EXISTS` para `reservas`, `historial_reservas`, `registro_idempotencia` e índices). |
| `public/index.html`, `public/styles.css`, `public/app.js` | Frontend web servido en `/`: `Vista Cliente` (con Keycloak OIDC PKCE vía `GET /config`), `Consola QA` y los 4 modales. |
| `tests/setupTests.ts`, `tests/helpers/tokenHelper.ts` | Setup de entorno Jest y generador de tokens RSA de prueba. |
| `tests/unit/*` (12 archivos) | Tests unitarios aislados de validador, auth middleware, `HttpClient`, M2/M4/M5/M7, `serviceToken`, RabbitMQ, Redis, validación de reservas y `schedulerService`. |
| `tests/integration/*` (4 archivos) | `health.test.ts`, `reservationLifecycle.test.ts`, `activationAndWebhook.test.ts`, `concurrencyAndSecurity.test.ts`. |
| `tests/e2e/e2e-server.ts`, `tests/e2e/reservas.spec.ts` | Servidor autónomo E2E (`:18080` + `:18089`) y 5 pruebas reales en navegador Chromium con Playwright (`E2E-1` a `E2E-5`). |
| `k6/jwks-mock.js`, `k6/openapi-mocks.js`, `k6/m7-init.sql`, `k6/reservas-load.js` | Mocks auxiliares y scripts de carga k6 (hasta 1000 VUs reportado en `bitacora.md`). |
| `observability/m9-dashboard.json` | Dashboard de Grafana preparado con métricas y logs OTLP de M9. |
| `.github/workflows/ci.yml`, `docker-publish.yml` | Pipelines CI/CD (build, Jest con Postgres/Redis/RabbitMQ, SAST Semgrep y publicación en GHCR `ghcr.io/frre-ds/m9_g8`). |
