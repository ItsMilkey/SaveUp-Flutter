# F20 — Cerrar el menú de creación y conservar grupos plegados

## Objetivo

Cerrar el menú de creación y conservar grupos plegados.

## Prerrequisito

P1 · F6a.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Permitir cerrar el menú «+» tocando fuera o usando Atrás. Guardar el estado plegado al navegar y volver mediante una clave por mes e ID de grupo, con una clave propia para Sin grupo. Mantenerlo durante la sesión de la app.

## Pruebas y criterios de aceptación

Tocar fuera cierra solo el menú y no abre formularios. Plegar un grupo, cambiar de pantalla y volver conserva ese estado. Verificar también un grupo expandido, Sin grupo y el cambio de mes sin copiar estados entre grupos.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F20 en el [backlog](README.md).
