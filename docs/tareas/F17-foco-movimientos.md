# F17 — Corregir el foco del monto en Movimientos

## Objetivo

Corregir el foco del monto en Movimientos.

## Prerrequisito

P0 · F3.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Movimientos](F3-movimientos.md).

## Alcance

En el formulario de movimiento, escribir una descripción y pasar a Monto mediante toque o acción del teclado. Aislar qué recupera el foco tras el cambio y corregirlo en el formulario real. Conservar el texto y las validaciones.

## Pruebas y criterios de aceptación

Monto conserva el foco y permite escribir después de editar Descripción. Volver a Descripción funciona voluntariamente. Verificar alta y, si comparte formulario, edición, con teclado real. Añadir una regresión de widget que reproduzca la secuencia.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F17 en el [backlog](README.md).
