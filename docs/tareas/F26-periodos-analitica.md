# F26 — Filtrar la tendencia y mejorar la lectura de Analítica

## Objetivo

Filtrar la tendencia y mejorar la lectura de Analítica.

## Prerrequisito

P2 · F10.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Analítica](F10-analitica.md).

## Alcance

Conservar las cuatro tarjetas KPI agrupadas y Top categorías. Hacer más visible la porción seleccionada del gráfico de categorías mediante contorno o cambio de tamaño, además del color. En la tarjeta de barras, navegar con flechas entre «Últimos 6 meses», «Últimos 3 meses» y «Último mes», con este último como vista inicial propuesta. Usar el mes seleccionado como fin de ventana y filtrar el historial ya cargado. Eliminar el subtítulo redundante, conservar la leyenda y rotular el eje Y como «Monto (CLP)». Alinear los porcentajes de Reparto por tipo a la izquierda como en Top categorías.

## Pruebas y criterios de aceptación

Las flechas recorren los tres periodos y quedan deshabilitadas en sus extremos. Cambiar el rango no genera nuevas solicitudes. Verificar recorte, orden y cambio de mes, historial escaso, eje Y, leyenda, alineación y resaltado inequívoco tras tocar una porción.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F26 en el [backlog](README.md).
