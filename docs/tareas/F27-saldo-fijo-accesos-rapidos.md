# F27 · Saldo fijo y accesos rápidos en Inicio

Estado · Etapas 1 a 3 implementadas y verificadas en Android con API local. Las etapas 4–7 quedan planificadas. Alcance inicial · Frontend Flutter.

## Punto de partida

Inicio tiene un encabezado fijo con «SaveUp», campana y menú. El saludo y el importe se compactan durante los primeros 48 dp, pero pertenecen al scroll y acaban saliendo de pantalla. El panel crema ya ocupa todo el ancho y dibuja un contorno superior. Dentro, el resumen de meta e ingresos ocupa dos columnas fijas. Existe también una tarjeta independiente de Planificación debajo de Movimientos.

La referencia visual es [Inicio](../Design_System/INICIO_REFERENCIA_VISUAL.md). Las fuentes de datos descritas aquí ya existen en el [contrato](../contrato/openapi.json) y la [guía de consumo](../contrato/CLIENTE_FLUTTER.md). La implementación propuesta reutiliza esas lecturas.

## 1. Saldo visible durante todo el scroll

| Estado | Composición |
| --- | --- |
| Al abrir Inicio | Campana a la izquierda, «SaveUp» al centro y menú a la derecha. Saludo, saldo grande e indicadores de entradas y gastos en el bloque naranja. |
| Primeros 48 dp | Una transición ligada al gesto reduce el saldo. El título de marca cede su lugar conforme se compacta el encabezado. |
| Scroll profundo | El encabezado queda anclado con el importe centrado y su rótulo breve «Saldo total». Campana y menú siguen accesibles. La bienvenida y los indicadores dejan espacio al contenido. |
| Al volver arriba | Regresan la marca, el saludo y el saldo grande. Con movimiento reducido, el cambio de estado es inmediato. |

Probar un encabezado anclado integrado con el scroll, con una sola representación accesible del saldo. Medir su altura con el tamaño real de texto, incluidos montos largos. Conservar estados de carga y error dentro del encabezado, acceso a la navegación y área segura. La tarjeta inferior sigue desplazándose bajo el bloque fijo.

El panel crema continúa de borde a borde. El primer ensayo sube el radio superior de **24 a 32 dp** y el trazo de **1.5 a 2 dp**, con el mismo grosor en recta y curvas y sombra suave. La captura en el emulador decide si el radio necesita ajuste. La forma se lee desde arriba y conserva la continuidad lateral al ras de la pantalla.

## 2. Accesos rápidos

Una **ficha** es una tarjeta del carrusel. Puede mostrar un indicador, un recurso elegido o una pareja de indicadores monetarios simples, como ingresos y gastos. Una ficha de entidad tiene una función principal, con una cifra o pareja «usado / previsto» y hasta una señal secundaria cuando el dato esté disponible. Tocar una ficha abre la sección correspondiente. La apertura del detalle exacto se incorpora cuando la navegación existente permite identificar ese recurso.

| Configuración | Presentación |
| --- | --- |
| 0 fichas | Una acción pequeña «Añadir acceso», sin tarjetas vacías. |
| 1 ficha | Una tarjeta estática, sin gesto horizontal, flechas ni paginador. |
| 2 a 5 fichas | Carrusel horizontal manual, una ficha principal por página y un punto táctil por posición. El punto activo está relleno y cada punto tiene una etiqueta accesible. El orden se edita en el selector. |
| 5 fichas configuradas | El editor muestra «5 de 5» y permite sustituir, quitar o reordenar. |

**Límite recomendado: 5 fichas, con hasta 2 indicadores simples por ficha.** Son hasta cuatro deslizamientos desde la primera hasta la última, con espacio para combinar dinero del mes, una meta, una deuda y dos seguimientos de planificación o presupuesto. El límite controla la navegación y la carga visual. Las consultas se agrupan por fuente, así que cinco fichas no equivalen a cinco peticiones independientes. Revisar el límite tras usar la primera versión.

### Tamaño y gestos

- Dimensionar cada ficha según su contenido dentro de un máximo común. El ancho de referencia es el del resumen actual, que ocupa el ancho de pantalla menos **56 dp**. Las fichas simples pueden ser más estrechas y bajas.
- Al mostrar dos importes, colocarlos en una fila si caben. Con importes largos, fuente ampliada o pantalla estrecha, apilarlos. Los montos conservan el formato CLP y la precisión. El límite de altura es visual y flexible ante accesibilidad.
- En el carrusel, mantener estable la altura del contenedor mientras se desliza horizontalmente. Cada tarjeta conserva su ancho visible y se puede alinear dentro del área de página. El texto multilínea y los estados de error pueden ampliar el alto necesario.
- Usar desplazamiento manual y encaje por página. El gesto vertical sigue desplazando Inicio. Los botones y enlaces dentro de la ficha quedan disponibles para toque, teclado y lector de pantalla. No usar reproducción automática.
- Mostrar la edición con un botón de lápiz y mantener visibles los puntos cuando corresponda. Bajo carga, error o recurso ausente, la ficha conserva su identidad y posición. Ofrecer «Reintentar» para fallas y «Elegir otro» si el recurso desapareció o dejó de estar disponible.

### Catálogo propuesto y fuentes

| Ficha | Qué puede configurar la persona | Fuente y dato |
| --- | --- | --- |
| Ingresos o gastos del mes | Ingresos, gastos o ambos en una ficha | `resumenMesProvider` · `ingresoReal` y `gastoRealTotal` de `GET /planes/{mes}` |
| Meta de ahorro | Seleccionar una meta propia, u optar por la destacada automática actual | `metasProvider` · monto actual y objetivo si existe, con progreso cuando la meta tiene objetivo positivo |
| Deuda | Seleccionar una deuda propia | Controlador de Deudas · monto pendiente y, cuando el dominio lo provea, dato de cuota o vencimiento |
| Planificación · resumen | Elegir monto libre, margen de seguridad o total planificado | `resumenMesProvider` · `remanenteLibre`, `margenSeguridadPct` o `planificadoTotal`. Mostrar el modo del plan cuando explica la base del cálculo. |
| Planificación · grupo | Elegir un grupo del mes | El plan ya entrega `grupos` con `real` y `planificado` |
| Planificación · partida | Elegir una partida del mes | El plan ya entrega `partidas` con `real`, `montoPlanificado` y estado |
| Presupuesto | Elegir resumen general o categoría con seguimiento disponible | Ejecución de Presupuesto y ejecución por categoría del contrato. Mostrar el real frente al límite u objetivo cuando esté disponible. |
| Colaboraciones | Elegir una meta, deuda directa o deuda grupal compartida | Lecturas autenticadas de Colaboraciones · monto actual frente al objetivo de la meta, o saldo pendiente de la deuda |
| Reportes · ingresos y gastos | Añadir una vista previa gráfica del mes de negocio en curso | `resumenMesProvider` · `ingresoReal` y `gastoRealTotal`. Al tocar la ficha se abre Reportes. |
| Analítica · tendencia | Elegir una vista previa de ingresos y gastos de los últimos 1, 3 o 6 meses | Historial mensual que ya usa Analítica. Al tocar la ficha se abre Analítica. |

#### Fichas de Reportes

- Primera ficha propuesta: **Ingresos y gastos del mes**, con dos barras, el mes visible y los importes en CLP. Conservar las etiquetas y el resumen accesible del gráfico. En una ficha estrecha o con texto ampliado, reacomodar las etiquetas y las cifras.
- Tocar la ficha abre **Reportes** (`/reportes`). La vista previa usa los agregados del mes que Inicio ya consulta. La pantalla Reportes se dedica actualmente a configurar y exportar archivos CSV o PDF. La ficha se puede abrir sin generar ni descargar un archivo.
- La ficha cuenta dentro del límite de cinco y usa el mismo comportamiento de tarjeta estática o carrusel. Distinguir carga, error y ausencia de datos de un importe válido igual a cero. Probar la apertura de Reportes desde la tarjeta estática y desde el carrusel.
- Incorporar variantes como tendencia mensual o gasto por categoría después de confirmar que los datos y períodos disponibles coinciden con lo que promete cada gráfico.

#### Fichas de Analítica

- Primera ficha propuesta: **Tendencia de ingresos y gastos**, con barras compactas y el período visible. El editor ofrece los rangos de 1, 3 y 6 meses de [F26](F26-periodos-analitica.md), con el mes de negocio actual como fin de ventana. El rango se guarda con la ficha.
- Reutilizar el historial y las reglas de recorte de Analítica. Compartir la lectura entre fichas que consulten el mismo historial. Cuando hay pocos meses, mostrar los disponibles e indicar la cobertura. Ofrecer un resumen accesible de las series, distinguir los estados de carga y error, y mantener legibles las cifras con texto ampliado.
- Al tocar la ficha se abre **Analítica** (`/analitica`). La ficha cuenta dentro del límite de cinco, se muestra estática si es la única y se integra al carrusel si hay más. Los controles de detalle y de cambio de período de la pantalla completa siguen disponibles en Analítica.

Usar el mes de negocio de Santiago y los valores calculados que ya devuelve el backend. «Libre» conserva el significado de `remanenteLibre` y «margen» el de `margenSeguridadPct`. El presupuesto y la planificación mantienen sus etiquetas y fórmulas propias. Los porcentajes o montos ausentes se muestran como indisponibles según el estado documentado. Un monto cero válido conserva su valor.

Una selección de grupo o partida se vincula a su identificador y al contexto del mes. Cuando cambia el mes, resolver el grupo si su identificador está presente en el plan nuevo. Una partida que ya no está disponible pide una nueva selección. Una partida copiada con otro ID no se vincula por coincidencia de nombre. Las metas y las deudas conservan la selección por ID y tipo de recurso.

### Editor y persistencia

- Abrir un editor desde Inicio. Agregar una ficha elige primero el tipo y luego el indicador o recurso, si aplica. Reordenar con arrastre y alternativa mediante botones. Guardar y Cancelar hacen explícito el estado de edición.
- Guardar una configuración local, versionada y separada por cuenta, sobre el mecanismo `SharedPreferencesAsync` ya usado en el frontend. Persistir tipos, opciones e identificadores, con una clave de cuenta estable. Las cifras y los nombres se leen de sus fuentes. Una cuenta nueva no hereda los accesos de otra. La sincronización entre dispositivos queda para una decisión posterior de contrato.
- Primer uso propuesto: mostrar Ingresos y Gastos del mes como una ficha estática editable. La meta automática actual queda disponible junto a la selección manual. Guardar cero fichas conserva esa elección.
- Mantener la tarjeta independiente de Planificación durante la primera entrega. Revisar su ubicación al validar el catálogo de Planificación para evitar duplicar exactamente el mismo dato y acción.
- Compartir la lectura del plan con el saldo y la tarjeta de Planificación existentes. Consumir las otras fuentes según las fichas configuradas y el selector activo, sin cargar todos los catálogos cada vez que se abre Inicio. El estado de edición de Planificación queda a cargo de su controlador actual.

**Ampliaciones después del catálogo inicial:** plantillas de selección rápida como «Dinero del mes» o «Seguimiento de una meta», y un acceso de próximo vencimiento cuando los datos actuales permitan expresarlo. Priorizar las opciones que eviten visitas repetidas a otra pantalla.

## 3. Etapas de implementación

Cada etapa termina con **un commit local del frontend**, en español, y con pruebas verificadas. Las etapas se ejecutan en orden una vez aprobado el plan.

| Etapa y commit propuesto | Entrega | Criterio de cierre |
| --- | --- | --- |
| 1 · `feat(inicio): fija el saldo y refuerza el panel principal` | Encabezado expandido y compacto, saldo fijado durante todo el scroll y contorno más redondeado | El saldo sigue visible en la última fila, la marca desaparece al compactarse, ambos botones del encabezado responden y las esquinas se ven uniformes |
| 2 · `feat(inicio): permite configurar los accesos rápidos mensuales` | Modelo versionado, editor, persistencia por cuenta, ficha adaptable, carrusel 0/1/2–5, ingresos/gastos y meta personal | Se puede guardar, quitar y ordenar. Un acceso es estático y dos o más son navegables. Se conserva la elección al reiniciar y se aísla por cuenta |
| 3 · `feat(inicio): añade accesos a deudas y planificación` | Selección de deuda, indicadores libres, margen y planificado, grupos y partidas | Las cifras coinciden con sus pantallas. Cambio de mes, recursos eliminados, montos cero y campos ausentes tienen una salida clara |
| 4 · `feat(inicio): añade accesos a presupuesto y colaboraciones` | Resumen o categoría de Presupuesto y selector de meta/deuda compartida | Los roles, cifras y estados coinciden con la sección de origen. Los recursos revocados ofrecen volver a elegir |
| 5 · `feat(inicio): añade accesos gráficos a Reportes` | Ficha seleccionable de ingresos y gastos con gráfico compacto y apertura de Reportes | El gráfico coincide con los agregados del mes, se adapta al ancho y al texto ampliado y abre Reportes sin iniciar una exportación |
| 6 · `feat(inicio): añade accesos gráficos a Analítica` | Ficha de tendencia con período seleccionable y apertura de Analítica | Las barras coinciden con el historial y el rango elegido. La ficha sigue siendo legible con datos escasos y abre Analítica |
| 7 · `docs(inicio): consolida la referencia de accesos rápidos` | Capturas de los estados, referencia visual y contrato de interacción documentados tras la validación integrada | Guía de diseño y ficha F27 actualizadas con el resultado de la matriz local |

### Verificación local

- En cada commit, ejecutar `flutter analyze`, `flutter test` y las pruebas de widget pertinentes. Los cambios al catálogo llevan casos para sus mapeos y estados. Probar configuración vacía, una ficha, cinco fichas, orden, reinicio y cambio de cuenta.
- Usar PostgreSQL local en Docker y Spring Boot con el contrato actual. Ejecutar la app Flutter en el emulador Android con `API_BASE_URL=http://10.0.2.2:8080/api/v1`.
- Preparar dos cuentas de prueba y datos de mes activo, grupo con partidas, meta propia, deuda propia, presupuesto y recursos compartidos. Comparar cada ficha con su pantalla de origen y repetir con un recurso que dejó de estar disponible.
- Para Reportes, comparar el gráfico con los agregados mensuales de Inicio y confirmar que tocar la ficha abre la pantalla Reportes sin disparar la exportación.
- Para Analítica, comparar los rangos de 1, 3 y 6 meses con la tendencia de la pantalla completa, probar un historial parcial y verificar la navegación desde una ficha estática y desde el carrusel.
- Revisar tema claro, oscuro y Bold, texto al 100 % y al 200 %, montos largos y un ancho móvil estrecho. Capturar Inicio arriba, compacto, al final, una ficha y carrusel, más el editor.
- Probar gestos diagonales, selección de página por puntos, deslizamiento hasta la última fila, navegación flotante y hojas modales. Con reducción de movimiento, verificar la transición inmediata y que se conserve la interacción.
