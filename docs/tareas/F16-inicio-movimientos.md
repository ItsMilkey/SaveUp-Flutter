# F16 — Inicio, Movimientos, menú ≡ y campana

## Objetivo

Separar el inicio real de la lista de movimientos, rediseñar ambas pantallas según el esquema
aprobado y reorganizar la navegación: Metas pasa a destino del shell y las opciones que vivían
en «Más» se mueven a un menú lateral `≡` con cabecera de usuario y campana de notificaciones
sobre la actividad de colaboraciones.

## Prerrequisito

- F0–F8, F10–F13 implementadas. F9 (push) y F14/F15 no son prerrequisito.
- No requiere backend ni sincronización de contrato: usa agregados ya existentes
  (`GET /planes/{mes}`, `GET /metas/me`, `GET /colaboraciones/actividad/me`).

## Lecturas previas

- `docs/CONTEXT.md` (D18 y D19).
- `docs/Design_System/REWORK_UI_PLAN.md` (§3 invariantes, §9 estado).
- `docs/tareas/F12-navegacion.md` (nota de supersesión de destinos).
- `lib/app/app_shell.dart`, `lib/app/router.dart`, `lib/app/routes.dart`.
- `lib/features/movimientos/presentation/movimientos_screen.dart` y su controlador.
- `lib/features/colaboraciones/presentation/colaboraciones_screen.dart` (actividad).

## Alcance

- **Inicio** (`/home`, nuevo `features/inicio`): app bar de marca con campana y `≡`; saludo;
  saldo total centrado sobre el fondo naranja con chips de entradas y gastos del mes. El saludo
  y el monto se reducen durante los primeros 48 dp de scroll. La tarjeta crema de ancho completo
  tiene un borde superior visible en las esquinas redondeadas. Las flechas verde y roja
  identifican los montos de entradas y gastos. El resumen en dos columnas es más angosto que
  la tarjeta «Movimientos», que incluye sus filas y «Ver todos». La marca va centrada en el
  encabezado sin línea divisoria. «Nuevo» y la barra flotan sobre el contenido desplazable.
- **Movimientos** (`/movimientos`, dentro del shell): app bar con volver; tarjeta de balance del
  mes con barra gruesa y «x % gastado» debajo; control «Filtrar por» con dos selectores,
  categoría y fecha (tipo dentro de la hoja de categoría, fechas desde/hasta en la de fecha);
  lista con icono de categoría y tinte por signo. Se conservan scroll infinito, pull-to-refresh,
  swipe para eliminar y tap para editar.
- **Navegación**: destinos `Inicio · Deudas · Plan · Presupuesto · Metas`; se elimina «Más» como
  acción y `Metas` deja de abrirse desde el menú.
- **Menú `≡`**: panel lateral derecho con cabecera de usuario, «Ajustes» y grupo destructivo.
  Contiene Colaboraciones, Analítica, Reportes, Tema, Cambiar contraseña, Términos y privacidad,
  Eliminar cuenta y Cerrar sesión (Design System solo en debug).
- **Campana**: badge con eventos `accionRequerida || !leida`; hoja con la actividad; marcar
  leído y navegar a Colaboraciones. La hoja de Notificaciones vuelve a consultar la actividad
  al abrirla o al refrescar Inicio, con una petición a `GET /colaboraciones/actividad/me`.
- La referencia a color usa un encabezado naranja, paneles azules para los movimientos y
  un fondo celeste para el menú. Las superficies se adaptan a claro, oscuro y Bold.
- Tokens y componentes del design system como única fuente; tres temas obligatorios.

## Decisiones de presentación

- **Agregados mensuales.** «Ingresos del mes» y el balance salen de `GET /planes/{mes}`
  (`resumen.ingresoReal`, `gastoRealTotal`, `disponibleReal`). El contrato no expone agregados
  semanales y la app no suma movimientos: si producto pide «última semana», se abre cambio de
  contrato en LITE y esta tarea se detiene.
- **«x % gastado» = `gastoRealTotal / ingresoReal`.** Sin ingreso del mes no se dibuja la barra;
  se muestra un CTA hacia Plan.
- **Meta destacada** = la de fecha límite futura más próxima; si no hay, la primera con
  `montoObjetivo`; si no hay metas, estado vacío con CTA a Metas.
- **Inicio y Movimientos comparten `movimientosProvider`** mediante `asegurarInicializado()`:
  Inicio inicializa; Movimientos solo refresca si ya hay datos.
- **`≡` en las cinco raíces del shell**; la campana, solo en Inicio.

## Pruebas

- `test/features/inicio/home_screen_test.dart`: saludo, saldo, meta destacada, ingresos del mes,
  cinco filas, «Ver todos», FAB y estados vacío/error por tarjeta.
- `test/features/movimientos/movimientos_screen_test.dart`: app bar con volver; filtro por
  categoría envía `categoriaId` y reinicia `page=0`; preset de fecha envía `desde/hasta`;
  balance oculto sin ingreso; editar y borrar sin regresiones.
- `test/app/router_test.dart`: `/home` ya no es la lista; `/movimientos` conserva la nav con
  Inicio marcado; `/metas` es destino del shell.
- `test/core/design_system/*`: `NeoStatCard`, `NeoFilterChip`, `NeoMenuPanel`,
  `NeoNotificationButton`, `NeoProgress` y navegación con cinco destinos (goldens incluidos).
- `test/features/colaboraciones/*`: `listarActividad` hace una sola petición y marca leído.
- `flutter analyze`, `flutter test` y verificación en emulador Android con backend local en
  claro, oscuro y Bold, con text scaling 1.0 y 2.0.

## Fuera de alcance

- Cambios de contrato, DTOs, fórmulas o cualquier agregado semanal.
- Push/FCM: la campana es in-app y usa la actividad ya existente.
- Rediseñar Deudas, Plan o Presupuesto más allá de agregar el botón `≡` en su app bar.
- Persistir el estado de filtros entre sesiones.

## Criterios de aceptación

- Al abrir la app con sesión se ve Inicio (saludo, saldo, resumen y movimientos recientes), no
  la lista completa de movimientos.
- «Ver todos» y el FAB llevan a Movimientos y a Nuevo movimiento; volver regresa a Inicio con la
  nav marcada en Inicio.
- La barra de balance muestra `gastoRealTotal / ingresoReal` y se oculta sin ingreso del mes.
- Los filtros de categoría y fecha se reflejan en la query y se pueden quitar uno a uno.
- La nav tiene cinco destinos y Metas abre su pantalla sin botón volver.
- `≡` abre el panel con la cabecera del usuario y todas las opciones; «Eliminar cuenta» y
  «Cerrar sesión» siguen funcionando.
- La campana muestra el conteo correcto, marca leído y navega a Colaboraciones.
- Tres temas, text scaling 2.0 sin overflow, targets ≥48 dp, `flutter analyze` limpio y suite
  en verde.

## Entrega

- Implementación solo en frontend; un commit por lote en `rework/ui`, en español, con
  `docs/CONTEXT.md` (D18/D19) y `REWORK_UI_PLAN.md` (§9/§10) actualizados.

## Estado por lote

| Lote | Alcance | Estado |
|---|---|---|
| 1 · Design system | `NeoProgress`, `NeoStatCard`, `NeoFilterChip`, `NeoMenuPanel`, `NeoNotificationButton` con showcase, tests y goldens | cerrado (`3b84cbb`) |
| 2 · Navegación | cinco destinos con Metas, `≡` en las raíces, `/movimientos` en el shell | cerrado (`c676f2b`) |
| 3 · Inicio | `HomeScreen` en `/home`, saldo, resumen (meta destacada e ingresos), recientes y FAB | cerrado (`e8657b5`) |
| 4 · Movimientos | balance del mes con «x % gastado», filtros por categoría y fecha, fila con icono | cerrado (`0d540ae`) |
| 5 · Campana y cierre | `≡` con cabecera de usuario y campana con `GET /colaboraciones/actividad/me` | cerrado (commit de cierre de F16) |
