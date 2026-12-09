# F23 — Unificar los nombres y aclarar el resumen de Planificación

## Objetivo

Unificar los nombres y aclarar el resumen de Planificación.

## Prerrequisito

P2 · F6a.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Renombrar la superficie general a «Planificación» y la acción inicial a «Crear planificación». Conservar «partida» para los ítems individuales y «grupo» para sus agrupaciones. Actualizar el resumen a «Planificado», «Libre» con «Lo que aún no ocupas» y «Margen» con «Porcentaje libre del ingreso de referencia».

## Pruebas y criterios de aceptación

Revisar título, accesos, estado vacío y CTA. Comprobar los textos y el significado del resumen con ingreso positivo, ausente, cero y sobreplanificación, según `PLAN_FORMULAS.md`.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F23 en el [backlog](README.md).
