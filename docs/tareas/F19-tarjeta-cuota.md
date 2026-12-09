# F19 — Distinguir las cuotas de deuda en Planificación

## Objetivo

Distinguir las cuotas de deuda en Planificación.

## Prerrequisito

P1 · F6a, F4.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Separar la variante vinculada según `deudaId`. Alinear nombre y monto, mostrar «Enlazada a {deudaNombre}» con la misma tipografía y añadir un menú de tres puntos arriba a la derecha con Editar y Eliminar. Respetar las restricciones de edición del vínculo. Para cuotas pendientes o parciales, «Pagar» abre el detalle de esa deuda por ID. Usar `estadoCuota` e incluir el caso de vínculo desactualizado.

## Pruebas y criterios de aceptación

Una cuota `PAGADA` muestra «Cuota pagada» como único estado y carece de CTA de pago. Pendientes y parciales acceden a la deuda correcta y ningún estado de ejecución general aparece en esta variante. Verificar los tres estados, edición, eliminación, vínculo desactualizado y retorno después de pagar.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F19 en el [backlog](README.md).
