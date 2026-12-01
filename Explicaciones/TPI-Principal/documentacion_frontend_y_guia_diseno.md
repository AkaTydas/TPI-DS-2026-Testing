# Documentación del Frontend (`public/`) y Guía de Rediseño Seguro

Esta guía explica cómo está armado el frontend de **Módulo 9 (Reservas Programadas)** dentro de `2026-08-TPI/public/`, qué partes se pueden rediseñar con total libertad para mejorar la experiencia de usuario y **qué IDs, clases y comportamientos no se deben romper** para que sigan andando la lógica (`app.js`) y los tests E2E de Playwright (`tests/e2e/reservas.spec.ts`).

---

## 1. Estructura de archivos del Frontend

El frontend es JavaScript vanilla puro servido directamente por Express (`express.static` en `/`) desde `2026-08-TPI/public/`:

| Archivo | Rol | ¿Se puede tocar para rediseñar? |
| :--- | :--- | :--- |
| `public/index.html` | Maquetado de la app: navbar, banner de estado, **Vista Cliente** (`#viewClient`), **Consola QA** (`#viewTech`) y 4 modales. | **Sí**, respetando los IDs y atributos `data-*` listados abajo. |
| `public/styles.css` | Estilos completos, tema oscuro (`:root` variables), layout responsive y estados visuales. | **Sí, 100% libre**, solo manteniendo la clase utilitaria `.hidden { display: none !important; }` y clases de estado usadas por JS. |
| `public/app.js` | Estado en memoria/localStorage, PKCE con Keycloak, fetch contra la API (`/reservas`, `/health`, `/config`), renderizado de tarjetas/modales y Consola QA. | **Solo si hace falta**, y validando siempre con `node --check public/app.js` + `npm run test:e2e`. |

---

## 2. Arquitectura funcional de `public/index.html` y `public/app.js`

La interfaz tiene **dos modos** en la misma página y **cuatro modales**:

1. **Barra superior (Navbar)**
   - Selector de modo entre **Vista Cliente** (`#btnModeClient`) y **Consola QA** (`#btnModeTech`).
   - Indicador rápido de salud (`#btnHealthPill`, `#healthChipText`).
   - Acceso a Swagger (`/docs`).
   - Botón de sesión/autenticación (`#btnOpenSession`, `#sessionIcon`, `#sessionLabel`).

2. **Banner de estado global (`#statusBanner`) — RNF-15**
   - Muestra el feedback de las acciones recientes (éxito, advertencia, error) con `#statusIcon`, `#statusBadge`, `#statusMeta`, `#statusMessage` y botón de reintento `#btnRetryLast`.

3. **Vista Cliente (`#viewClient`)** — *Foco principal para rediseño UX*
   - Columna/panel de **Nueva Reserva** (`#formClientCreate`): chips rápidos de lugares (`.place-chip` en `.chip-row`), direcciones y coordenadas, selector visual de vehículo (`#vehAuto`, `#vehMoto` → sincronizan el input oculto `#cTipoVehiculo`), fecha/hora (`#cFechaLocal` + accesos rápidos `[data-client-offset]`) y zona horaria (`#cZonaHoraria`).
   - Columna/panel de **Mis Reservas**: botón refrescar (`#btnClientRefresh`), barra de filtro por `clienteId` para roles `OPERADOR`/`SERVICIO` (`#clientRoleFilterBar`), estado vacío (`#clientEmptyState`), lista dinámica de tarjetas (`#clientTripsList` con `.trip-card`) y paginación (`#clientPager`, `#btnClientPrev`, `#clientPagerInfo`, `#btnClientNext`).

4. **Consola QA (`#viewTech`)** — *Herramienta técnica para testing de API*
   - No hace falta rediseñarla estéticamente salvo mejoras menores: sirve para probar idempotencia, errores de borde (`400`/`403`/`409`/`422`), pagos/webhooks M7, paralelismo e inspección cruda HTTP (`#httpConsole`).

5. **Los 4 Modales (`.modal-backdrop` + `[data-close-modal]` + `.hidden`)**
   - `#modalSession`: Login Keycloak OIDC PKCE (`#btnKeycloakLogin`), pegado manual de JWT (`#jwtToken`, `#btnApplyToken`, `#btnPasteToken`, `#btnClearToken`) y generador rápido con JWKS mock (`#mockSub`, `#mockRolePreset`, `#curlTokenPreview`).
   - `#modalReschedule`: Reprogramar fecha/hora, vehículo o zona horaria (`#formClientPatch`).
   - `#modalCancel`: Cancelar viaje con advertencia de tarifa/ventana (`#mCancelWarning`), chips de motivos (`.reason-chip`) y campo libre (`#mCancelMotivo`).
   - `#modalHistory`: Línea de tiempo de eventos (`#mHistoryTimeline`).

---

## 3. Contrato DOM Protegido (¡NO borrar ni renombrar!)

Tanto `public/app.js` como `tests/e2e/reservas.spec.ts` buscan elementos por estos selectores exactos. Podés moverlos de lugar, cambiarles el contenedor HTML, envolverlos en nuevas tarjetas o cambiar todo su CSS, **siempre que existan con el mismo `id` / `data-*` / etiqueta esperada**:

### 3.1. Navbar, Banner y Vistas principales
| Selector | Para qué se usa |
| :--- | :--- |
| `#btnModeClient`, `#btnModeTech` | Alternar entre `#viewClient` y `#viewTech`. |
| `#btnHealthPill`, `#healthChipText` | Chequeo rápido de `/health`. |
| `#btnOpenSession`, `#sessionIcon`, `#sessionLabel` | Abrir `#modalSession` y mostrar usuario/estado logueado. |
| `#statusBanner`, `#statusIcon`, `#statusBadge`, `#statusMeta`, `#statusMessage`, `#btnRetryLast` | Banner de resultados de la API (usa clases `banner-*`). |
| `#viewClient`, `#viewTech` | Contenedores raíz de cada modo (se ocultan con `.hidden`). |

### 3.2. Vista Cliente (`#viewClient`)
| Selector | Para qué se usa |
| :--- | :--- |
| `#formClientCreate` | Formulario `POST /reservas`. |
| `#cOrigenDir`, `#cDestinoDir` | Inputs de dirección origen y destino. |
| `#cOrigenLat`, `#cOrigenLng`, `#cDestinoLat`, `#cDestinoLng` | Coordenadas enviadas al backend. |
| `.chip-row[data-target="origin"] .place-chip`, `.chip-row[data-target="dest"] .place-chip` | Chips de direcciones rápidas; deben conservar `data-dir`, `data-lat`, `data-lng`, `data-alias`. |
| `#vehAuto`, `#vehMoto`, `[data-vehicle]`, `#cTipoVehiculo` | Tarjetas de selección de vehículo y el campo sincronizado. |
| `#cFechaLocal`, `#cZonaHoraria`, `[data-client-offset]` | Fecha/hora local, timezone y botones de "en X min". |
| `#btnClientSubmit` | Botón de confirmar reserva. |
| `#btnClientRefresh`, `#clientRoleFilterBar`, `#cFilterClienteId`, `#btnClientFilterGo` | Refresco y filtro de listado. |
| `#clientEmptyState`, `#clientTripsList`, `.trip-card` | Estado vacío y lista donde JS inyecta tarjetas `.trip-card`. |
| `#clientPager`, `#btnClientPrev`, `#clientPagerInfo`, `#btnClientNext` | Controles de paginación. |
| Textos de botones en tarjetas: `Reprogramar`, `Cancelar`, `Activar en M5`, `Historial` | Playwright y la lógica de acciones interactúan con estos botones generados por `renderClientTrips`. |

### 3.3. Modales (`#modalSession`, `#modalReschedule`, `#modalCancel`, `#modalHistory`)
| Modal | Selectores obligatorios |
| :--- | :--- |
| Todos los modales | Clase `.modal-backdrop`, `.hidden` para ocultar/mostrar, y atributos `[data-close-modal]` en botones de cierre. |
| `#modalSession` | `#jwtState`, `#jwtSub`, `#jwtRoles`, `#jwtExp`, `#btnKeycloakLogin`, `#oidcConfigHint`, `#jwtToken`, `#btnApplyToken`, `#btnPasteToken`, `#btnClearToken`, `#jwksMockUrl`, `#mockSub`, `#mockRolePreset`, `#customRequestId`, `#curlTokenPreview`, `#btnCopyCurlToken`. |
| `#modalReschedule` | `#formClientPatch`, `#mPatchId`, `#mPatchFechaLocal`, `#mPatchVehiculo`, `#mPatchZona`. |
| `#modalCancel` | `#formClientCancel`, `#mCancelId`, `#mCancelWarning`, `.reason-chip[data-reason]`, `#mCancelMotivo`. |
| `#modalHistory` | `#mHistoryTimeline`. |

### 3.4. Consola QA (`#viewTech`)
Conservar íntegros sus IDs actuales para no romper las pruebas técnicas ni `E2E-5`:
- Salud y configuración: `#apiBaseUrl`, `#healthHttp`, `#healthDb`, `#healthRedis`, `#healthRabbit`, `#lastRequestId`, `#btnHealth`.
- Creación técnica: `#formCreate`, `#btnNewIdemp`, `#btnReuseIdemp`, `#createClienteId`, `#createIdempKey`, `#createTipoVehiculo`, `#createZonaHoraria`, `#createFechaHora`, `[data-offset-min]`, `#origenDir`, `#destinoDir`, `#origenLat`, `#origenLng`, `#destinoLat`, `#destinoLng`, `#origenAlias`, `#destinoAlias`, `#btnPresetOutOfBounds`, `#btnPresetSameOriginDest`, `#btnPresetValidCoords`.
- Listado y selección: `#paginationInfo`, `#listClienteId`, `#listPage`, `#listSize`, `#btnList`, `#btnPrevPage`, `#btnNextPage`, `#lookupId`, `#btnGetById`, `#reservationsList`, `#selectedIdBadge`, `#selectedSummary`.
- Tabs de operación: `.tab[data-tab]`, `.tab-panel`, `#tabPatch`, `#patchTipoVehiculo`, `#patchZonaHoraria`, `#patchFechaHora`, `#btnPatch`, `#btnPatchEmpty`, `#tabCancel`, `#cancelMotivo`, `#btnCancel`, `#btnCancelParallel`, `#tabActivate`, `#btnActivate`, `#btnActivateParallel`, `#webhookResultado`, `#webhookSolicitudId`, `#btnWebhook`, `#tabHistory`, `#btnHistory`, `#historyList`.
- Consola HTTP: `#btnToggleLogOrder`, `#btnClearLog`, `#httpConsole`.

### 3.5. Clases CSS que JS manipula dinámicamente
En `public/styles.css` (vars en `:root` y breakpoints `960px`, `980px`, `600px`), podés cambiar colores, tipografías, bordes y grillas libremente, pero **conservá el funcionamiento** de:
- `.hidden` (`display: none !important;`)
- `.active` / `.selected` (para tabs, modo cliente/QA, selector de vehículo, chips)
- `.banner-info`, `.banner-ok`, `.banner-warn`, `.banner-err`
- `.status-pill` y `.st-*` (badges de estado de reserva)
- `.trip-card` (tarjetas de viaje)

---

## 4. ¿Qué SÍ podés cambiar con total libertad vs. qué NO?

### Podés cambiar sin miedo:
- **Paleta de colores, tipografía, espaciados, bordes y tema** (ej. pasar de modo oscuro a modo claro estilo app de viajes/Uber/Cabify, o mejorar contraste y jerarquía visual).
- **Layout de la Vista Cliente** (ej. pasos más claros en el formulario de reserva, ocultar por defecto los inputs numéricos de lat/lng detrás de un acordeón "Ver coordenadas", reordenar secciones, mejorar tarjetas `.trip-card` para que sean más legibles de un vistazo).
- **Textos, placeholders, títulos, subtítulos y mensajes de ayuda** en español claro para un usuario no técnico.
- **Responsive mobile** en `styles.css`.

### NO hagas esto:
- **No cambies ni elimines los `id` o atributos `data-*`** listados en la Sección 3. Si querés ocultar un campo técnico como latitud/longitud al cliente, ocultalo con CSS o dentro de un `<details>`, pero dejá el `<input id="cOrigenLat">` en el DOM con un valor válido.
- **No cambies los endpoints, payloads ni validaciones en `app.js`** salvo que conozcas el contrato del backend (OpenAPI `/docs`).
- **No renombres las etiquetas visibles** de los botones clave (`Reprogramar`, `Cancelar`, `Activar en M5`, `Historial`) sin actualizar también `tests/e2e/reservas.spec.ts`.

---

## 5. Prompt listo para copiar y darle a una IA que te ayude a rediseñar

Si vas a usar ChatGPT, Claude, Cursor o Antigravity para rediseñar el frontend, pegale estas instrucciones al principio de la conversación:

> Estoy rediseñando únicamente la UX/UI de la **Vista Cliente** del Módulo 9 en `2026-08-TPI/public/index.html` y `2026-08-TPI/public/styles.css`.
> Reglas estrictas:
> 1. Lee `public/app.js` y `tests/e2e/reservas.spec.ts` antes de editar nada.
> 2. **No modifiques `public/app.js` ni la Consola QA (`#viewTech`)** salvo que sea estrictamente necesario y esté justificado.
> 3. Conserva exactamente todos los `id`, `name`, clases manipuladas por JS (`.hidden`, `.place-chip`, `.reason-chip`, `.trip-card`, `.modal-backdrop`, `.status-pill`, `.st-*`, `.banner-*`, `.tab`) y atributos `data-*` (`data-close-modal`, `data-target`, `data-dir`, `data-lat`, `data-lng`, `data-alias`, `data-vehicle`, `data-client-offset`, `data-reason`, `data-tab`, `data-offset-min`).
> 4. Si querés simplificar campos técnicos en `#viewClient` (por ejemplo coordenadas `#cOrigenLat`, `#cOrigenLng`, `#cDestinoLat`, `#cDestinoLng`), ocultalos visualmente dentro de un bloque colapsable o con CSS, pero nunca los borres del DOM ni rompas sus valores por defecto.
> 5. Conserva el texto de los botones de acción de reserva (`Reprogramar`, `Cancelar`, `Activar en M5`, `Historial`) para no romper los selectores de Playwright.
> 6. Al terminar cualquier cambio, ejecutá `node --check public/app.js` y `npm run test:e2e` en `2026-08-TPI` y verificá que pasen los 5 tests E2E.

---

## 6. Flujo recomendado de trabajo en Git y verificación

Para no pisar `main` mientras se prueba el rediseño:

1. **Crear una rama aparte en `2026-08-TPI`:**
   ```bash
   git checkout -b feat/redisenio-ui-cliente
   ```
2. **Probar cambios visualmente** levantando el proyecto local o el servidor de E2E.
3. **Validar antes de commitear** que no se rompió ninguna interacción ni el JS:
   ```bash
   node --check public/app.js
   npm run test:e2e
   ```
   Debe devolver `5 passed`. Si querés ver el navegador paso a paso mientras corrés las pruebas:
   ```bash
   npx playwright test --headed
   ```
4. **Si todo pasa**, commitear en esa rama y abrir Pull Request o avisar al equipo para revisar antes de mergear a `main`.
