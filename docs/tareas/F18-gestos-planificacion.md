# F18 — Evitar cambios accidentales de monto al desplazarse

## Objetivo

Evitar cambios accidentales de monto al desplazarse.

## Prerrequisito

P0 · F6a.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Conservar el slider de las partidas manuales y exigir un ajuste deliberado. Probar arrastre horizontal desde el control y desplazamiento vertical o diagonal iniciado encima del slider. Mantener el recálculo local y el guardado por lote al confirmar el ajuste.

## Pruebas y criterios de aceptación

Desplazarse desde encima del slider puede mover la página sin cambiar el monto ni enviar un PATCH. Un ajuste deliberado con el slider actualiza el resumen local y persiste el monto. El control sigue siendo operable con tecnologías de asistencia. Probar en dispositivo y cubrir ambos gestos en widget.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F18 en el [backlog](README.md).
