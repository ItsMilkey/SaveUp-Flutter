# Contexto técnico — saveup_app

Documento de referencia para personas y agentes que trabajan en la app móvil de SaveUp
(Flutter, iOS y Android). Si algo no está aquí ni en el contrato del backend, no se asume:
se deja como `TODO` y se consulta.

> Este documento describe el estado objetivo. El avance real está en `docs/tareas/README.md`
> (casillas marcadas). Lo que aún no está implementado pertenece a la tarea pendiente
> correspondiente; no se reporta como discrepancia ni se adelanta.
## Fuente de verdad del backend

Copiar al repo (solo lectura, no editar a mano):

- `docs/contrato/openapi.json` — contrato de la API v1 (SaveUp Lite API 1.0.0).
- `docs/contrato/CLIENTE_FLUTTER.md` — guía de consumo escrita por el backend.
- `docs/contrato/PLAN_FORMULAS.md` — fórmulas exactas del plan mensual (T10c/T10d).
- `docs/contrato/plan-vectores.json` — vectores de referencia del plan; se regeneran desde el
  backend (`PlanVectoresTest`). Si aumenta su `version`, los tests de la app deben fallar hasta
  portar los cambios.

Si el backend cambia, se reemplazan esos cuatro archivos y se actualiza este documento.
Ante contradicción entre este documento y el contrato, manda el contrato.

## Arquitectura

- **Flutter** (iOS y Android) con Material 3.
- Organización **feature-first**: `lib/features/<feature>/{data,domain,presentation}`.
- Capas transversales en `lib/core/`:
  - `network/`: cliente HTTP (Dio), interceptores, almacenamiento de tokens.
  - `errors/`: fallas de la app y su mapeo desde `application/problem+json`.
  - `money/`: dinero con `Decimal`, su (de)serialización JSON y el formateador de
    entrada de montos.
  - `time/`: instantes UTC, fechas de calendario y zona de negocio.
  - `design_system/`: tokens, temas claro/oscuro/Bold y componentes Neo (átomos, moléculas,
    navegación y patrones). Las features importan solo el barrel; el sistema no
    conoce ninguna feature ni contiene lógica de negocio.
- Arranque: `lib/main.dart` (`ProviderScope` + `MaterialApp.router`).
- Configuración: `lib/app/config.dart` (solo `--dart-define`, sin defaults).
- Navegación: `lib/app/router.dart` (`go_router`, con redirección según sesión).
- Tema: `lib/app/theme.dart` (delega en `SaveUpTheme` del design system; Material 3
  claro/oscuro/Bold con tokens Neo y preferencia local de apariencia).

Regla de dependencias: `presentation` → `domain` ← `data`. `domain` no conoce Flutter ni
Dio. Nada de lógica de negocio en widgets. El backend es la única fuente de aritmética
financiera (saldos, intereses, cuotas, CAE): la app **muestra**, no recalcula. Única
excepción autorizada (D6): los campos del plan mensual que dependen solo de los montos
planificados se recalculan localmente durante el arrastre de sliders, con las fórmulas de
`docs/contrato/PLAN_FORMULAS.md` validadas por vectores.

## Convenciones

- Código y nombres de símbolos en **inglés**; documentación, textos de UI y commits en
  **español**.
- Archivos `snake_case.dart`; un widget público por archivo.
- Estado exclusivamente con **Riverpod**.
- Sin generadores de código (freezed, build_runner, openapi-generator) por ahora (ver D1).
- Sin `print`; errores propagados como `AppFailure`.
- `flutter analyze` sin issues y `flutter test` en verde antes de cerrar cualquier tarea.
- Los textos mostrables al usuario se deciden por `codigo` del error, nunca por `detail`.

## Entornos

| Entorno | `API_BASE_URL` |
|---|---|
| Android emulador | `http://10.0.2.2:8080/api/v1` |
| iOS simulador / local | `http://localhost:8080/api/v1` |
| Producción | `https://lite-backend-1wn9.onrender.com/api/v1` |

- `API_BASE_URL` es obligatoria (`AppConfig.ensureConfigured()` falla al arrancar si falta).
- HTTP sin TLS solo en debug (manifest debug de Android; `NSAllowsLocalNetworking` en iOS).
  Producción siempre HTTPS.
- Swagger UI y `/v3/api-docs` solo existen en dev: la app no los usa.
- Si el backend de producción está en un plan que se duerme por inactividad, la primera
  petición puede tardar minutos: el arranque lo absorbe con `serverWarmupProvider` (D12) en
  lugar de fallar (ver F0).
- TODO: staging y flavors (no se necesitan para el MVP).

## Autenticación y sesión

- Públicos: `POST /usuarios/register`, `POST /usuarios/login`, `POST /auth/refresh`,
  `POST /auth/logout`, `POST /auth/recuperar-contrasena`, `POST /auth/restablecer-contrasena`,
  `GET /app/version`. El resto exige `Authorization: Bearer <token>`.
- `login` y `refresh` devuelven `{ token, refreshToken, expiraEn }` (`expiraEn` es un instante UTC).
- **`register` NO inicia sesión**: responde `200 { message }`. Después hay que hacer login.
- Almacenamiento: `flutter_secure_storage` con las claves `saveup_jwt` y `saveup_refresh`.
  Nunca en `SharedPreferences`, logs ni código.
- Access token: 15 minutos. Refresh token: 90 días y **rotativo**: cada refresh entrega uno
  nuevo y revoca el anterior; reusar uno viejo se interpreta como robo y revoca la sesión.
- **Refresh en vuelo único (single-flight)**: si varias peticiones reciben `401 TOKEN_EXPIRADO`
  a la vez, solo una llama a `POST /auth/refresh`; las demás esperan ese resultado y reintentan
  con el token nuevo. Dos refresh simultáneos con el mismo token provocarían detección de
  reuso y cierre de sesión.
- `401 TOKEN_EXPIRADO` → refresh una sola vez y reintento una sola vez. Si el reintento vuelve
  a fallar, no hay más intentos.
- `401 REFRESH_INVALIDO` (o refresh que falla) → borrar ambos tokens y volver al login.
- Si el refresh falla por **red o timeout** (no es un 401), se conservan los tokens y se propaga
  `NetworkFailure`/`TimeoutFailure`: no se cierra la sesión por un problema de conectividad.
- No reintentar el login automáticamente con credenciales guardadas (no se guardan).
- Logout: `POST /auth/logout` con `{ refreshToken }`; se borran los tokens locales aunque la
  llamada falle. (Cuando exista push: antes, `DELETE /notificaciones/dispositivos`.)
- Login bloqueado: tras 5 fallos del par correo+IP → `429 INTENTOS_LOGIN_EXCEDIDOS` durante
  15 minutos, incluso con la contraseña correcta. Mensaje "Demasiados intentos; espera unos
  minutos" y reintento **manual**.
- Cambiar contraseña, restablecerla o eliminar la cuenta revoca todas las sesiones: la app
  borra tokens y pide login.
- Versión mínima: al arrancar, antes de cualquier login, `GET /app/version?plataforma=ANDROID|IOS&version=X.Y.Z`.
  Si falla por red, se degrada y se continúa (nunca bloquear por no poder consultar).

### Datos de usuario

- Registro: `rut` (`^\d{7,8}-[\dkK]$`, sin puntos, con guion), `nombre` y `apellido`
  (2–50), `email`, `contrasena`.
- El campo RUT se formatea mientras se escribe (`RutInputFormatter`):
  `123456789` → `12345678-9`, `12345678k` → `12345678-K`; limpia puntos y guiones,
  deja la K en mayúscula y limita a cuerpo de 7–8 dígitos + DV. `normalizeRut`
  agrega el guion a un cuerpo de 7 u 8 dígitos, con o sin K final, y el validador
  exige el formato anterior más el dígito verificador (módulo 11).
- **Política de contraseña** (registro, cambio y restablecimiento; el login NO la valida):
  8–64 caracteres, al menos una letra y un número, máximo 72 bytes en UTF-8 (tildes y 'ñ'
  pesan 2 bytes).

## Errores

Todo error llega como `application/problem+json`:
`{ type, title, status, detail, instance, codigo, errores?[{campo, mensaje}], idError? }`.

La app define `AppFailure` y mapea por `codigo`:

| `codigo` | HTTP | Comportamiento |
|---|---|---|
| `VALIDACION_FALLIDA` | 400 | Mostrar `errores[]` junto a cada campo. |
| `SOLICITUD_INVALIDA` | 400/405/415 | Error de integración: mensaje genérico, registrar. |
| `PARAMETRO_INVALIDO` | 400 | Parámetro/filtro mal enviado. |
| `DATOS_INVALIDOS` | 400 | Regla de negocio o monto inválido: mostrar `detail`. |
| `NO_AUTENTICADO` | 401 | Borrar tokens e ir al login. |
| `TOKEN_EXPIRADO` | 401 | Refresh único + reintento. |
| `REFRESH_INVALIDO` | 401 | Borrar tokens e ir al login. |
| `TOKEN_VERIFICACION_INVALIDO` | 400 | Token de restablecimiento inservible: pedir uno nuevo. |
| `CREDENCIALES_INVALIDAS` | 401 | "Correo o contraseña incorrectos" (genérico). |
| `INTENTOS_LOGIN_EXCEDIDOS` | 429 | Bloqueo de 15 min; reintento manual. |
| `PROHIBIDO` | 403 | Recurso de otro usuario: volver atrás. |
| `NO_ENCONTRADO` | 404 | Estado vacío o refrescar. |
| `CONFLICTO_REGLA_NEGOCIO` | 409 | Mostrar `detail`; no reintentar solo. |
| `USUARIO_YA_REGISTRADO` | 409 | Sugerir iniciar sesión o recuperar cuenta. |
| `DEUDA_SOBREPAGO` | 409 | Ajustar el monto del pago. |
| `ERROR_INTERNO` | 500 | Mensaje genérico + `idError` para soporte. |

Además: fallas locales (sin conexión, timeout, respuesta no parseable) tienen su propio tipo.
Un `codigo` desconocido cae en una falla genérica conservando status y `detail`.

## Dinero y porcentajes

- Los montos viajan como **número JSON con escala 2** (`12500.00`), no como string.
  Entrada: máximo 13 enteros + 2 decimales.
- En el dominio, el dinero es **siempre `Decimal`** (`package:decimal`). Prohibido `double`
  en dominio, estado y UI.
- El único lugar donde puede aparecer `num`/`double` es el borde de serialización
  (`lib/core/money/money_json.dart`): al leer, `Decimal.parse(n.toString())`; al enviar,
  validar escala ≤ 2 y magnitud < 10^13 y convertir. Ese archivo tiene pruebas de ida y vuelta.
- Los movimientos se envían con monto **positivo**: el signo lo impone el backend según el
  `tipoMovimiento`.
- Porcentajes y tasas llegan **en porcentaje** (`1.5` = 1,5 %). No dividir ni multiplicar por 100.
- Presentación en CLP sin decimales: `$1.234.567`. Es solo formato; el valor interno conserva
  sus decimales. TODO: confirmar con producto si se muestran centavos en algún caso.
- **Entrada de montos:** todos los campos de dinero usan `MoneyInputFormatter`
  (`moneyInputFormatters`): agrupa miles con punto mientras se escribe (`1000` →
  `1.000`), acepta coma decimal con máximo 2 decimales (`1000.50` → `1.000,50`) y al
  editar precarga el valor con `MoneyInputFormatter.format`. `Money.parseUserInput`
  acepta el texto ya formateado. Las tasas y porcentajes no usan este formateador
  porque no son dinero.

## Fechas y zonas horarias

- **Instantes** (`fecha`, `fechaCreacion`, `fechaRegistro`, `expiraEn`): ISO-8601 UTC con `Z`.
  Se convierten a hora local solo para mostrar.
- **Fechas de calendario** (`fechaLimite`, `fechaPrimeraCuota`, filtros `desde`/`hasta`):
  `yyyy-MM-dd`. No son UTC ni llevan zona: nunca pasar por `DateTime` con zona.
- El **mes de negocio** (presupuesto, resúmenes) se calcula en **America/Santiago**, no en la
  zona del dispositivo. Se usa el paquete `timezone` (Chile cambia de horario).
- Filtros `desde`/`hasta` en movimientos son ISO inclusivos; 400 si `desde > hasta`.

## Paginación

`page` desde 0; `size` entre 1 y 100 (50 por defecto en movimientos, 20 en pagos).

## Endpoints disponibles (v1)

- **Usuarios/Auth:** register, login, auth/refresh, auth/logout, auth/recuperar-contrasena,
  auth/restablecer-contrasena, `GET/DELETE /usuarios/me`, `PUT /usuarios/me/contrasena`.
- **Versión:** `GET /app/version`.
- **Movimientos:** `POST /movimientos`, `GET /movimientos/me`, `GET /movimientos/paginados/me`
  (filtros: desde, hasta, tipoMovimiento, categoriaId, montoMin, montoMax, q),
  `PUT/DELETE /movimientos/{id}`. Tipos: `INGRESO_GENERAL`, `GASTO_GENERAL`, `PAGO_DEUDA`,
  `ABONO_META`, `RETIRO_META`. Solo ingresos y gastos generales se editan/eliminan desde acá.
- **Saldos:** `GET /saldos/me` (`/saldos` también existe).
- **Categorías:** `GET /categorias`, `GET /categorias/sugerencia?texto&contexto` (hasta 3
  sugerencias con `confianza`/`motivo`; la respuesta repite el `texto` recibido y trae
  `ambigua=true` si la 1ª y la 2ª difieren en menos de 0.10), `PUT /categorias/{id}/tipo-preferido`,
  `GET /categorias/preferencias`.
- **Deudas:** `POST /deudas`, `GET /deudas/me`, `GET/PUT /deudas/{id}`, `POST /deudas/{id}/pagar`,
  `GET /deudas/{id}/pagos`, `GET /deudas/{id}/amortizacion`, `PATCH /deudas/{id}/cancelar`,
  `PATCH /deudas/{id}/fecha-primera-cuota` (fija el calendario sin cambiar montos ni
  condiciones, incluso con pagos; la última cuota se deriva al leer).
- **Simulador:** `POST /simulaciones/credito` (no persiste).
- **Presupuesto:** `GET/POST /presupuestos/me`, `GET/PUT /presupuestos/categorias/me`,
  `GET /presupuestos/{ejecucion,historial}/me`, `GET /presupuestos/categorias/ejecucion/me`,
  `GET /presupuestos/sugerencia-regla` (informativa: se acepta con `POST /presupuestos/me`).
- **Plan mensual:** `GET /planes/{mes}` (`?incluirReferencias=true` agrega referencias
  históricas a `porCategoria`), `POST /planes/{mes}/partidas`,
  `PUT/DELETE /planes/{mes}/partidas/{id}`, `PATCH /planes/{mes}/montos` (lote atómico de
  1 a 100 cambios, "todo o nada"; responde el plan completo; 409 sobre partidas vinculadas
  a deuda), `PUT /planes/{mes}/ingreso-referencia`, `POST /planes/{mes}/copiar-desde/{mesOrigen}`
  (los avisos van en `avisos[]`), `GET/POST /planes/grupos`, `PUT/DELETE /planes/grupos/{id}`.
  Las partidas traen `deudaNombre` cuando están vinculadas a una deuda.
- **Metas:** `POST /metas`, `GET /metas/me`, `PUT/DELETE /metas/{id}`, `POST /metas/{id}/{abonar,retirar}`.
- **Colaboraciones (T11, fase 1):** `POST/GET /colaboraciones/metas`, `POST/GET /deudas-directas`,
  `GET /invitaciones/me`, aceptar/rechazar por id o código y revocar; aportar/gastar/retirar/cambiar/salir/cancelar
  metas; pagar/condonar/cambiar saldo de deudas; decidir operaciones; consultar historial y bandeja
  `GET /actividad/me` + `PATCH .../leida`. Invitaciones de 7 días ligadas al correo; el código se muestra una vez al
  crear para copiarlo. La bandeja es in-app, sin correo ni push. Ver `docs/tareas/F14-colaboraciones.md`.
- **Colaboraciones (T12, fase 2):** `POST/GET /colaboraciones/deudas-grupales`,
  `PATCH .../cancelar`, `POST .../pagos` (con `imputaciones[]`), `PUT .../repartos`,
  `POST .../salir` (con `reasignaciones[]`), `POST .../operaciones/{op}/adelantos` e
  historial propio. Ver `docs/tareas/F15-colaboraciones-fase2.md`.
- **Reportes:** `GET /reportes/movimientos/exportar` (bytes + `Content-Disposition`).
- **Push:** `GET/POST/DELETE /notificaciones/dispositivos`. (`/notificaciones/recordatorios/ejecutar`
  es del cron del backend: la app no lo usa.)

## Decisiones tomadas

- **D1 — Sin generador OpenAPI por ahora.** La guía del backend propone `dart-dio` +
  `build_runner`, pero los modelos generados tipan el dinero como `num`/`double` (choca con la
  regla de dinero) y no resuelven el refresh ni los errores. Se escriben DTOs a mano, pequeños
  y por feature. Se reevalúa cuando haya más de ~15 DTOs.
- **D2 — Dinero:** `Decimal` en dominio; `num` solo en el borde JSON (ver arriba).
- **D3 — Refresh single-flight** en el interceptor de autenticación.
- **D4 — `register` no inicia sesión:** al terminar el registro se lleva al login con el correo
  precargado (un solo intento de login, sin automatismos).
- **D5 — Zona de negocio** con el paquete `timezone`, inicializado al arrancar.
- **D6 — Recálculo local en el plan mensual (sliders).** Durante el arrastre, la app recalcula
  localmente solo lo que depende de los montos planificados (`diferencia`, `porcentajeUsado`
  truncado DOWN a 2 decimales, `estado` por multiplicación cruzada — no se usa el porcentaje
  truncado —, `planificadoTotal`, `remanenteLibre`, `margenSeguridadPct`, `excedeIngreso`,
  los grupos afectados y `repartoPorTipo`), portando las fórmulas de
  `docs/contrato/PLAN_FORMULAS.md` a una clase pura de Dart. Seguimos sin recalcular
  `real`, la imputación de movimientos, `estadoCuota`, las referencias históricas ni ningún
  otro dato del servidor. La clase pasa los casos V01–V33 de `docs/contrato/plan-vectores.json`
  en la suite de tests. Al soltar el slider: `PATCH /planes/{mes}/montos` y el estado local se
  reemplaza por el plan que devuelve el servidor. Tope del slider:
  `monto actual + max(remanenteLibre, 0)`; sobreasignar es válido con aviso informativo.
  Cada mes conserva un solo plan y su modo. El interruptor «Usar saldo actual» persiste
  la elección sin editar el ingreso de referencia manual, las partidas ni los movimientos.
  En ese modo el recálculo local usa el saldo recibido y reserva únicamente la diferencia
  positiva de cada partida. El ingreso manual sigue siendo la base de la guía.
- **D7 — Pago desde la partida.** La tarjeta de una partida general del mes actual ofrece
  **Pagar**: registra un `GASTO_GENERAL` con `partidaId` (`POST /movimientos`, contrato ya
  existente) y recarga el plan. El monto se precarga con `planificado − real` y es editable
  (permite pagos parciales). El estado **Pagado** no se persiste: se deriva de
  `real ≥ planificado` (tarjeta verde, slider congelado y botón reemplazado por el cartel);
  si se borra el movimiento, la partida vuelve sola a pendiente. Las partidas vinculadas a
  una deuda y los meses distintos al actual no muestran el botón.
- **D8 — Asociar una deuda a una partida.** Desde el detalle de una deuda (junto al estado) se
  puede crear la partida del mes en curso; el alta de deuda ofrece la misma opción con un switch
  (desactivado por defecto). Usa `POST /planes/{mes}/partidas` con `deudaId` y, si falla, la deuda
  queda creada igual y el aviso se muestra al volver. La partida vinculada muestra `deudaNombre`
  (campo aditivo del contrato) en el plan; si la deuda no tiene cuota en el mes, el backend
  responde 409 y se muestra su `detail`. La asociación exige que la deuda tenga cuotas con fecha
  (`fechaPrimeraCuota`): el alta solo habilita el switch con el plazo "Por fechas". Si la deuda no
  tiene fechas, el detalle ofrece **Agregar fechas**: `PATCH /deudas/{id}/fecha-primera-cuota`
  (también con pagos; no toca montos ni condiciones) y sugiere la primera cuota para que la próxima
  impaga caiga en el mes actual.
- **D9 — Formato de entrada de dinero y RUT (solo presentación).** Todos los campos de
  dinero usan `MoneyInputFormatter` (`moneyInputFormatters`, en `core/money/`): agrupa
  miles con punto mientras se escribe (`1000` → `1.000`), acepta coma decimal con hasta
  2 decimales y al editar precarga el valor con `MoneyInputFormatter.format`; las tasas y
  porcentajes no lo usan. El RUT usa `RutInputFormatter`
  (`features/auth/presentation/`): `123456789` → `12345678-9`, `12345678k` →
  `12345678-K`, limpia puntos/guiones y limita a 7–8 dígitos más DV. `normalizeRut` cubre
  cuerpos de 7 y 8 dígitos, con o sin K. No cambia lo que se envía al backend.
- **D10 — Selector de categoría con uso e iconos.** El alta y la edición de movimientos
  eligen la categoría en una hoja inferior con `Recientes` (las 4 más recientes del mismo
  tipo) y `Frecuentes` (hasta 4 con 2 o más usos, solo cuando hay al menos 5 movimientos
  del tipo), y luego el catálogo agrupado en Necesidades/Deseos/Ahorro/Otros con icono y
  color. Respeta el contexto del contrato: ingreso solo SUELDO/OTROS; gasto excluye
  SUELDO/AHORRO. Las sugerencias del backend conservan su icono. Usa los movimientos ya
  cargados, así que no agrega peticiones.
- **D11 — Presentación del plan y la regla.** El inicio usa `NeoSliverAppBar` con la marca
  centrada y un saludo con el nombre; el plegado del plan se conserva en memoria por
  mes y grupo durante la sesión de usuario. Planificación muestra la distribución por
  categoría sobre el total planificado, en una tarjeta inicialmente plegada que recuerda
  su estado por mes durante la sesión. La guía plegable abre el detalle del mes mostrado
  y Presupuesto abre ese mismo detalle para el mes en curso. En la regla, la suma se
  muestra como estado (válida/inválida), los
  interruptores tienen ayuda contextual en un diálogo y cada porcentaje se edita con hasta
  2 decimales; el resto se rebalancea para sumar 100.00. Son cambios de `presentation` y no
  alteran cálculos ni contrato.
- **D12 — Alta sencilla de cuota fija para deudas.** El alta ofrece `Básico` (inicial) y
  `Avanzado`; la edición permanece en el formulario avanzado. El modo básico es solo para una
  cuota fija **sin interés adicional**: envía `cuotaFija` (`valorCuota`, `cantidadCuotas` y
  `fechaPrimeraCuota` opcional) junto al nombre, tipo y descripción opcional. No envía
  `condiciones`, `montoTotal` ni un total calculado, y no multiplica cuota por plazo en Flutter.
  Montos en `Decimal` con `MoneyInputFormatter`; cuota, total y plazo que se muestran después
  del alta provienen de `DeudaResponseDTO`. Los formularios básico y avanzado mantienen valores
  separados al alternar. La opción de crear partida solo aparece con calendario y sigue siendo
  una operación posterior: si falla, la deuda permanece y se conserva el aviso existente.
- **D13 — Navegación inferior flotante y deslizante.** `NeoBottomNav` mantiene los destinos y
  recibe la selección confirmada desde `AppShell.location`; el indicador elevado y el icono
  ampliado son animaciones efímeras de presentación. Tocar navega de inmediato; arrastrar por
  los cuatro destinos reales previsualiza y navega una vez al soltar. `Más` sigue siendo una
  acción por toque, no un destino ni una parada del gesto. Semantics ofrece botón/etiqueta/estado
  seleccionado y el arrastre no es requisito de accesibilidad. Se respetan `AppMotion`, temas
  claro/oscuro y `MediaQuery.disableAnimations`; no cambia el `ShellRoute` ni el backend.
 - **D14 — Tema Bold y selección local de apariencia.** La app conserva `Sistema` como opción
  inicial y añade `Claro`, `Oscuro` y `Bold`. Bold es una variante clara de papel/tinta con bloques
  pastel y acentos vibrantes; se selecciona desde `Más → Tema`, en una pantalla que previsualiza
  las cuatro opciones y marca la activa. La selección se aplica al instante y se persiste
  localmente con `SharedPreferencesAsync`; no se sincroniza con el backend ni usa el storage de
   credenciales. Los estados financieros/errores conservan su semántica, y claro/oscuro no cambian.
- **D15 — Colaboraciones fase 1.** La sección está en `Más → Colaboraciones`; metas compartidas no se operan desde
  la ficha individual. El destinatario autenticado acepta/rechaza por id ligado a su correo, además de poder usar el
  código opaco. Aportes/gastos/pagos pendientes no se muestran como efectivo confirmado. Tras un movimiento
  confirmado se refrescan saldos, movimientos, metas y ejecución presupuestaria. La app muestra las atribuciones y
  saldos devueltos por el backend; no calcula el prorrateo ni sus centavos.
- **D16 — Colaboraciones fase 2 (deuda grupal).** La deuda compartida con un tercero vive en
  `Colaboraciones → Deudas` (alta con reparto y cuotas; el FAB ofrece directa o compartida) y además se lista en la
  pantalla `Deudas` con distintivo "Compartida" que redirige a Colaboraciones para operarla; no se gestiona desde la
  ficha individual. El pago sugiere imputaciones (proporcional al pendiente o equitativa) pero la app no calcula el
  reparto definitivo: solo prellena y valida sumas exactas antes de enviar, y muestra lo que devuelve el backend
  (`imputacionesPago[]`, `cambiosResponsabilidad[]`). El botón de adelanto solo aparece en pagos confirmados de
  quien desembolsó con partes a otras personas; el backend sigue siendo quien autoriza. La responsabilidad original
  nunca se edita en la app: los repartos proponen montos sobre el pendiente y todos confirman.
- **D17 — Arranque tolerante al cold start.** El backend de producción vive en el plan free de
  Render, que duerme la instancia a los 15 min de inactividad; el primer request puede tardar
  ~3 min. Antes del chequeo de versión, el splash llama a `serverWarmupProvider.ensureAwake()`,
  que sondea `GET /` (público, sin token, cualquier estado HTTP cuenta como "arriba") con
  presupuesto de 4 min y reintentos; pasados 10 s avisa "Despertando el servidor…". Si se agota
  el presupuesto, se muestra el error con reintento en vez de continuar a ciegas. No cambia el
  contrato ni agrega endpoints: el keep-alive del servidor se resuelve fuera de la app
  (`backend/infra/keepalive-worker/`) y esta capa solo cubre el caso residual.
- **D18 — Inicio y Movimientos son pantallas distintas.** `/home` muestra el saludo y el saldo
  total centrados con chips de entradas y gastos del mes. El saludo y el monto se compactan al
  desplazar Inicio. El saldo compacto permanece anclado y sustituye a la marca al bajar.
  Una tarjeta principal agrupa el resumen de dos columnas y los recientes
  con «Ver todos». Su superficie ocupa todo el ancho hasta la navegación.
  Una tarjeta debajo muestra el monto libre y el modo de la planificación del mes,
  con acceso directo a Planificación.
  `/movimientos` (dentro del shell, con volver) concentra el balance con el porcentaje bajo
  la barra, los selectores de categoría y fecha y la lista paginada. «Nuevo» queda sobre la
  navegación sin ocupar el área de scroll. Los agregados son **mensuales**: ingresos y balance salen de
  `GET /planes/{mes}` (`resumen.ingresoReal`, `gastoRealTotal`, `disponibleReal`), porque el
  contrato no expone agregados semanales y la app no suma movimientos. El «% gastado» es
  `gastoRealTotal / ingresoReal` y solo se dibuja cuando hay ingreso. La meta destacada es la de
  fecha límite futura más próxima; si no hay, la primera con objetivo. Inicio y Movimientos
  comparten `movimientosProvider` mediante `asegurarInicializado()` para no pisarse.
- **D19 — Navegación con Metas y menú lateral.** La nav inferior queda en
  `Inicio · Deudas · Planificación · Presupuesto · Metas`; «Más» deja de ser acción y su slot lo ocupa
  Metas, que pasa a ruta del shell. Las opciones de cuenta y secciones secundarias viven en un
  panel lateral derecho abierto con `≡` desde las cinco raíces, con cabecera de usuario y grupo
  destructivo. La campana (solo en Inicio) cuenta la actividad de colaboraciones con la regla
  `accionRequerida || !leida` y usa una lectura propia de `GET /colaboraciones/actividad/me`
  (una petición, no el snapshot de cinco). No hay push ni contrato nuevo.

## Pendientes / fuera del alcance actual

- Push (FCM): requiere proyecto Firebase y, para iOS, cuenta de Apple Developer de pago (APNs).
  En producción el backend lo tiene desactivado; el registro de dispositivos sí funciona.
- Recuperación de contraseña por correo: en producción el envío está pendiente de activación
  en el backend. La UI debe decir que el envío aún no está disponible.
- Textos legales: `legalVersionsProvider` gestiona las **versiones dinámicas**
  (`versionTerminos`/`versionPrivacidad` desde `GET /app/version`) y el visor de
  `/legales` ya está implementado (F2), pero el **cuerpo renderizado es un
  placeholder estático** en `features/account/domain/legal_documents.dart`; se
  reemplazará cuando exista el endpoint (o fuente) del contenido legal oficial.
- Publicación en tiendas: fuera del MVP. Para iOS requerirá build en CI con el SDK vigente.
