# F21 — Aclarar cuánto se ha usado y cuánto queda en cada partida

## Objetivo

Aclarar cuánto se ha usado y cuánto queda en cada partida.

## Prerrequisito

P1 · F6a, [F18](F18-gestos-planificacion.md).

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Para partidas manuales, alinear nombre y monto planificado con el mismo peso visual. Poner Editar y Eliminar en el menú de tres puntos de arriba a la derecha. Mostrar el slider, «Has usado $X de $Y» y destacar «Te quedan $X» según `diferencia`. Cuando se exceda el plan, mostrar «Te pasaste por $X». Conservar «Pagar» según las reglas de disponibilidad vigentes.

## Pruebas y criterios de aceptación

El usuario identifica monto planificado, usado y restante sin interpretar etiquetas de ejecución. Probar casos bajo el monto, agotado y excedido, menú de acciones y disponibilidad de pago.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F21 en el [backlog](README.md).
