# Inicio Â· Referencia visual de SaveUp

Inicio (`/home`) es la referencia para rediseÃ±ar las pantallas de SaveUp. Su identidad combina tipografÃ­a de alto contraste, superficies de papel, un bloque de color para la informaciÃ³n principal, bordes de tinta y sombras duras en los controles y tarjetas interiores. Esta guÃ­a describe la implementaciÃ³n aprobada del frontend y quÃ© patrones se deben trasladar a otras pantallas. Complementa el [MASTER](MASTER.md) y el [contrato del design system](DESIGN_SYSTEM_PLAN.md).

## Referencia visual

| Inicio al entrar | Campana de notificaciones |
| --- | --- |
| ![Inicio con saldo centrado, tarjeta crema y controles flotantes](References/inicio/home.webp) | ![Hoja de notificaciones sobre Inicio con una invitaciÃ³n y un aporte](References/inicio/notificaciones.webp) |

Capturas de Android con la cuenta local de demostraciÃ³n, tema claro y texto al 100 %. La estructura siguiente identifica las capas, de arriba abajo y de fondo a frente.

```text
Inicio
â”œâ”€â”€ Fondo naranja y encabezado fijo
â”‚   â”œâ”€â”€ SaveUp centrado                       Campana Â· MenÃº
â”‚   â””â”€â”€ Saludo â†’ Saldo total â†’ importe â†’ indicadores de entradas y gastos
â”œâ”€â”€ Panel crema de borde a borde, con esquinas superiores redondeadas
â”‚   â”œâ”€â”€ Resumen compacto en papel Â· Meta de ahorro â”‚ Ingresos del mes
â”‚   â””â”€â”€ Panel de Movimientos Â· tÃ­tulo y Ver todos
â”‚       â””â”€â”€ Filas en papel Â· seÃ±al + concepto / fecha y categorÃ­a / monto
â””â”€â”€ Sobre el contenido
    â”œâ”€â”€ + Nuevo abajo a la derecha
    â”œâ”€â”€ Barra flotante Â· Inicio Â· Deudas Â· Plan Â· Presupuesto Â· Metas
    â””â”€â”€ Hojas y paneles modales por encima de la navegaciÃ³n
```

La vista tiene un solo foco dominante, el importe del saldo. El naranja identifica su zona, el crema agrupa la informaciÃ³n de seguimiento y el cian hace reconocible la lista. En el primer vistazo deben distinguirse el saldo, el resumen y el principio de Movimientos. El amarillo concentra las acciones destacadas.

## Paleta por funciÃ³n

Usar los roles de [SaveUpColors](../../lib/core/design_system/theme/saveup_colors.dart), que derivan de [AppColors](../../lib/core/design_system/tokens/app_colors.dart). Los hexadecimales de la tabla permiten reproducir el aspecto en un diseÃ±o externo. En Flutter, el tema resuelve el valor.

| Rol | Claro | Oscuro | Bold | Uso en Inicio |
| --- | --- | --- | --- | --- |
| `dashboardHeader` | `#FF8A3D` | Mezcla del canvas con naranja al 30 % | `#FF8A3D` | App bar y bloque del saldo, formando un fondo continuo |
| `surfaceAlt` | `#FFF8E7` | `#1A1A1A` | `#FFE1B5` | Panel principal de ancho completo |
| `surface` | `#FFFDF7` | `#232323` | `#FFF8E8` | Resumen, filas, chips, botones de icono y cuerpo de la barra |
| `movementPanel` | `#57D9E8` | Mezcla del canvas con cian al 27 % | `#59C9B8` | Fondo del grupo de movimientos |
| `menuPanel` | Papel y cian al 22 % | Superficie oscura y cian al 22 % | Papel Bold y verde agua al 22 % | Fondo del menÃº lateral |
| `canvas` | `#F7F1E3` | `#0E0E0E` | `#FFEDD4` | Fondo general del tema y base de las mezclas oscuras |
| `ink` / `border` | `#111111` | `#F7F1E3` | `#111111` | Texto e iconos principales, contornos |
| `muted` | `#6B6B6B` | `#A8A8A8` | `#5A4C52` | Fecha, categorÃ­a y metadatos |
| `primary` | `#FFD43B` | `#FFD43B` | `#FFD43B` | Â«NuevoÂ» y destino activo |
| `tertiary` | `#F45B9A` | `#F45B9A` | `#FA7265` | Fondo del icono de meta y barra de avance |
| `success` | `#3DDC97` | `#3DDC97` | `#3DDC97` | Fondo del icono de ingresos y estado Â«NuevaÂ» |
| `positiveText` | `#1E7A4C` | `#6EE7B7` | `#1E7A4C` | Entradas, ingresos y movimientos positivos |
| `negativeText` | `#B42318` | `#FF8A80` | `#B42318` | Gastos, importes negativos y acciones destructivas del menÃº |
| `savingsText` | `#0E7490` | `#67E8F9` | `#0E7490` | Importe de la meta |
| `danger` | `#E5484D` | `#E5484D` | `#E5484D` | Contador de la campana |
| `accent` | `#B79CFF` | `#B79CFF` | `#A78BFA` | Avatar y evento que requiere respuesta |

Usar `ink` sobre la superficie de su propio tema y `onAccentSurface` sobre un bloque de acento claro, incluso en oscuro. `NeoSurface` decide el primer plano cuando recibe un color explÃ­cito. Conservar un indicio ademÃ¡s del color para los estados, como signo, flecha, etiqueta o icono. El importe total es neutro sobre el naranja, incluso cuando es negativo.

## TipografÃ­a, espacio y volumen

| Elemento | Tratamiento |
| --- | --- |
| Marca Â«SaveUpÂ» | Archivo Black 20, centrada, en una barra de 64 dp mÃ¡s el Ã¡rea segura del sistema. Sin lÃ­nea divisoria. |
| Saludo | Space Grotesk de 22 a 14, con el nombre en peso 700. AlineaciÃ³n centrada. |
| Etiqueta Â«Saldo totalÂ» | `titleMedium` de 16 con peso 700 e icono de cartera. La etiqueta mantiene su tamaÃ±o nominal durante el scroll. |
| Importe del saldo | Archivo Black de 48 a 32, altura de lÃ­nea 1.05, tracking âˆ’0.5 y cifras tabulares. Montos en CLP con separadores locales. |
| TÃ­tulo de Movimientos | `titleLarge` de 18, peso 700. Â«Ver todosÂ» se lee como acciÃ³n de la secciÃ³n. |
| TÃ­tulos de las columnas | `bodySmall` de 12, peso 700, en caja de oraciÃ³n. Los importes del resumen usan `NeoMoneyText` de 14. |
| Concepto de una fila | `titleSmall` de 14, peso 600. El importe va a la derecha en 18, peso 600 y cifras tabulares. La fecha y la categorÃ­a usan `bodySmall` de 12. |
| Indicadores del saldo | `NeoBadge` compacto de 11, peso 600, con icono de 12 y separaciÃ³n de 4 dp. El fondo es papel y la flecha lleva el color semÃ¡ntico. |
| BotÃ³n Â«NuevoÂ» | Space Grotesk de 15, peso 700, icono + de 18 y separaciÃ³n de 8 dp. |
| Barra inferior | Etiquetas de 10 en el diseÃ±o base. Cada destino mantiene su icono y nombre accesible. |

La escala de espacio es **4, 8, 12, 16, 24, 32 y 48 dp**. Los radios principales son **8, 12, 16 y 24 dp** y `pill` define la cÃ¡psula. El borde fino es **1.5 dp**, el regular **2 dp**, el fuerte **3 dp**. Los tokens de densidad definen el punto de partida de cada superficie.

| Densidad | Padding base | Borde | Sombra |
| --- | ---: | ---: | --- |
| `hero` | 24 | 3 | `lg`, desplazamiento (6, 6) |
| `section` | 16 | 2 | `md`, desplazamiento (4, 4) |
| `list` | 12 | 1.5 | `sm`, desplazamiento (2, 2) |
| `table` | 8 | 1 | Sin sombra |

La sombra dura tiene desenfoque cero. En claro y Bold usa tinta. En oscuro usa el texto claro con 24 % de opacidad. El panel crema de Inicio tiene un tratamiento propio, con sombra suave hacia arriba y trazo superior, descrito a continuaciÃ³n.

## ConstrucciÃ³n de la pantalla

### Encabezado y saldo

- El `AppBar` queda fijo. La marca estÃ¡ centrada y las acciones circulares de campana y menÃº quedan a la derecha, sobre el mismo naranja del saldo. Los botones secundarios usan papel, borde regular y sombra `sm`.
- La secciÃ³n del saldo tiene 16 dp horizontales, 12 dp iniciales arriba y 16 dp abajo. El saludo y el bloque del saldo estÃ¡n separados por 8 dp. Debajo del importe, los indicadores de entradas y gastos se centran en un `Wrap`, con separaciÃ³n horizontal de 8 dp y vertical de 4 dp.
- Entradas usa una flecha verde ascendente (`north_east`) y gastos una roja descendente (`south_east`). El monto queda visible y la descripciÃ³n se conserva en el tooltip y en el nombre accesible.
- `SliverLayoutBuilder` lee el desplazamiento y reduce ambos tamaÃ±os linealmente durante los primeros **48 dp**. Un ajuste simultÃ¡neo del padding superior mantiene la bienvenida visible durante ese tramo. DespuÃ©s, el contenido continÃºa desplazÃ¡ndose bajo el encabezado fijo. Volver al inicio del scroll recupera el tamaÃ±o grande.
- Con reducciÃ³n de movimiento se usa el tamaÃ±o compacto desde el inicio. El contenido escaso conserva espacio suficiente para recorrer el tramo de compactaciÃ³n cuando el movimiento estÃ¡ habilitado.

### Panel principal y resumen

- `HomePanelFrame` pinta una superficie continua de borde a borde. El radio de 24 dp pertenece a las esquinas superiores. Un trazo Ãºnico de 1.5 dp sigue la recta y las dos curvas y termina a ras de los lados. La sombra superior usa `theme.shadowColor` al 12 %, desplazamiento vertical de âˆ’4 dp y desenfoque de 12 dp. El panel se funde con el contenido inferior sin lÃ­neas verticales ni una segunda franja.
- El panel empieza a **24 dp** del resumen interior, con mÃ¡rgenes de **16 dp** para Movimientos. El resumen aÃ±ade **12 dp** a cada lado, para un margen total de **28 dp**. Entre resumen y Movimientos hay **16 dp**.
- `TarjetasResumen` es una sola superficie de papel en densidad `list`, dividida en dos columnas iguales. El separador central mide 1.5 dp y deja 8 dp en ambos extremos. Cada columna tiene 12 dp horizontales y 8 dp verticales. Los iconos de 18 dp tienen 4 dp de padding por lado, radio de 8 dp y van junto al tÃ­tulo. El valor empieza 4 dp por debajo.
- La meta destacada muestra nombre, monto y avance cuando corresponde. El estado vacÃ­o dice Â«Sin meta todavÃ­aÂ» y la columna abre Metas. Ingresos muestra el agregado del mes. Cada columna tiene sus propios estados de carga y error con reintento.

### Movimientos recientes

- `MovimientosRecientes` usa `NeoSurface` en densidad `section` con fondo `movementPanel` y padding de 12 dp. El tÃ­tulo y Â«Ver todosÂ» comparten cabecera. `OverflowBar` permite colocar la acciÃ³n debajo cuando el texto ampliado ya no cabe en una lÃ­nea.
- Hasta cinco filas reutilizan `MovimientoFila` y `NeoListItem`. Cada fila es de papel, con radio de 12 dp, densidad `list` y 8 dp de separaciÃ³n. La seÃ±al lateral mide 5 Ã— 36 dp y la flecha usa el mismo sentido y color que el signo del monto. El concepto y los metadatos pueden ocupar varias lÃ­neas. En el caso editable se conserva la interacciÃ³n de la fila.
- El tÃ­tulo Â«MovimientosÂ» y Â«Ver todosÂ» permanecen como anclas de lectura en carga, error y vacÃ­o. Cada estado se muestra dentro del panel.

### Acciones flotantes y navegaciÃ³n

- `AppShell` extiende su cuerpo bajo `NeoBottomNav` en Inicio. El `NeoScaffold` de Inicio tambiÃ©n extiende el scroll bajo el pie de Â«NuevoÂ». El pie es transparente y respeta el espacio ocupado por la barra mediante `SafeArea`. AsÃ­, detrÃ¡s de ambos controles siguen viÃ©ndose el contenido y las filas.
- Â«NuevoÂ» es una cÃ¡psula amarilla alineada a la derecha, con 16 dp de margen horizontal y 4 / 8 dp de separaciÃ³n vertical en su pie. La barra usa una cÃ¡psula de papel, radio `pill`, borde de 2 dp y sombra `lg`. Su Ã¡rea base mide 72 dp de alto, con mÃ¡rgenes seguros de 16 dp a los lados y un mÃ­nimo de 12 dp abajo. El indicador activo es un cÃ­rculo amarillo de 44 dp con el icono de 28 dp.
- El Ã¡rea desplazable reserva al final la altura de los controles. La Ãºltima fila se puede llevar por encima de Â«NuevoÂ» y quedar disponible para lectura y toque. La raÃ­z de la barra conserva la zona segura del sistema.
- La navegaciÃ³n usa la animaciÃ³n rÃ¡pida de 200 ms con `easeOutCubic` para el indicador. Los tokens de movimiento tambiÃ©n definen 120 ms para presiÃ³n y 300 ms para entrada de pÃ¡gina. Los componentes respetan la reducciÃ³n de movimiento del sistema.

### Campana y menÃº

| Superficie | ComposiciÃ³n |
| --- | --- |
| Campana | Icono delineado sobre papel. El contador rojo compacto aparece arriba a la derecha cuando hay pendientes y visualmente llega hasta Â«99+Â». El nombre accesible comunica el conteo. |
| Hoja de Notificaciones | Hoja inferior del navegador raÃ­z, por encima de la barra. Tiene tirador, Ã¡rea segura, cabecera Â«NotificacionesÂ» con Â«Ver todoÂ» y lista con scroll. El contenido se limita al 78 % de la altura de pantalla. Cada fila usa papel, icono de 20 en bloque de 36, tÃ­tulo, descripciÃ³n, fecha y chevrÃ³n. Â«Requiere respuestaÂ» va en amarillo y Â«NuevaÂ» en verde. TambiÃ©n se muestran los estados de carga, error y vacÃ­o. |
| MenÃº lateral | Panel derecho a toda altura, ancho del 86 % con tope de 380 dp, fondo `menuPanel`, borde izquierdo de 3 dp y sombra `lg`. La cabecera incluye avatar de 48 dp, nombre, correo y cierre. Las opciones y Ajustes forman grupos separados de las acciones destructivas. Cada fila tiene una altura mÃ­nima de 48 dp y conserva la zona segura y el scroll. |

## CÃ³mo trasladar este lenguaje a otra pantalla

| DecisiÃ³n | PatrÃ³n que se reutiliza |
| --- | --- |
| JerarquÃ­a | Dar el mayor peso tipogrÃ¡fico al dato o tarea principal de esa pantalla. Integrar los controles secundarios en su encabezado o secciÃ³n. |
| Capas | Usar un fondo de tema reconocible y agrupar el contenido relacionado en una superficie. Aplicar las cÃ¡psulas, radios, bordes y sombras con el mismo orden de elevaciÃ³n. |
| Color | Usar roles semÃ¡nticos del tema. Reservar el amarillo para la acciÃ³n o selecciÃ³n principal, el color de secciÃ³n para orientar y el papel para el contenido que se lee. |
| Cifras y filas | Dar a los montos cifras tabulares, posiciÃ³n estable, signo y tono semÃ¡ntico. Colocar datos complementarios en una segunda lÃ­nea que pueda crecer con la fuente. |
| Acciones fijas | Cuando corresponda una acciÃ³n flotante, dejar visible el contenido debajo y calcular el espacio final para que la Ãºltima fila se pueda tocar por encima de los controles. Mostrar las hojas modales por encima del shell. |
| AdaptaciÃ³n | Usar el naranja, el panel a todo ancho, las dos columnas o la compactaciÃ³n solo cuando respondan a la jerarquÃ­a y el recorrido de la pantalla que se estÃ¡ diseÃ±ando. |

### RevisiÃ³n de una pantalla rediseÃ±ada

- Comparar en tema claro, oscuro y Bold, con escala de texto 1.0 y 2.0 y un ancho mÃ³vil estrecho. Revisar tÃ­tulos largos, montos grandes y etiquetas de navegaciÃ³n.
- Comprobar contraste de texto y contornos, foco y semÃ¡ntica, y objetivos de toque de al menos 48 dp. Verificar que signos, flechas, etiquetas y estados sigan siendo comprensibles sin color.
- Recorrer estados normal, vacÃ­o, carga y error. Probar curvas de entrada, presiÃ³n, marcha atrÃ¡s y reducciÃ³n de movimiento donde existan.
- Desplazar hasta la Ãºltima fila y abrir los modales. Confirmar que ninguna acciÃ³n flotante impida activar un elemento y que las hojas queden encima de la barra.
- Verificar el comportamiento con `flutter analyze`, `flutter test` y una captura o grabaciÃ³n del emulador.

## Mapa de implementaciÃ³n

| Parte | Fuente |
| --- | --- |
| ComposiciÃ³n, scroll e insets | [HomeScreen](../../lib/features/inicio/presentation/home_screen.dart) y [AppShell](../../lib/app/app_shell.dart) |
| Panel crema e indicadores del saldo | [HomePanelFrame](../../lib/features/inicio/presentation/widgets/home_panel_frame.dart), [SaludoInicio](../../lib/features/inicio/presentation/widgets/saludo_inicio.dart) y [TarjetaSaldoTotal](../../lib/features/inicio/presentation/widgets/tarjeta_saldo_total.dart) |
| Resumen y filas | [TarjetasResumen](../../lib/features/inicio/presentation/widgets/tarjetas_resumen.dart), [MovimientosRecientes](../../lib/features/inicio/presentation/widgets/movimientos_recientes.dart) y [MovimientoFila](../../lib/features/movimientos/presentation/widgets/movimiento_fila.dart) |
| Controles flotantes | [NuevoMovimientoFooter](../../lib/features/movimientos/presentation/widgets/nuevo_movimiento_footer.dart) y [NeoBottomNav](../../lib/core/design_system/components/navigation/neo_bottom_nav.dart) |
| Capas modales | [ActividadBellButton](../../lib/features/colaboraciones/presentation/widgets/actividad_bell_button.dart) y [NeoMenuPanel](../../lib/core/design_system/components/navigation/neo_menu_panel.dart) |
| Tema y tokens | [SaveUpTheme](../../lib/core/design_system/theme/saveup_theme.dart), [SaveUpColors](../../lib/core/design_system/theme/saveup_colors.dart) y [tokens](../../lib/core/design_system/tokens) |
| VerificaciÃ³n existente | [Pruebas de Inicio](../../test/features/inicio/home_screen_test.dart) y [pruebas de navegaciÃ³n](../../test/core/design_system/design_system_navigation_test.dart) |
