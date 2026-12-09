# F24 — Visualizar el dinero planificado por categoría

## Objetivo

Visualizar el dinero planificado por categoría.

## Prerrequisito

P2 · [F23](F23-textos-planificacion.md).

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Reemplazar la tabla de reparto en Planificación por una torta titulada «Distribución por categoría», alimentada por `porCategoria[].planificado` y actualizada con el recálculo local. La porción representa la proporción del total planificado. Tocar una categoría muestra nombre, monto planificado, porcentaje del total y gasto registrado identificado como tal. Ofrecer una leyenda seleccionable y retirar de la UI los diferenciales en puntos.

## Pruebas y criterios de aceptación

La torta se lee con y sin selección, actualiza sus valores al ajustar una partida y tiene un estado vacío con total cero. Verificar categorías con solo gasto real, categorías pequeñas y varias partidas de la misma categoría. Los puntos desaparecen de la UI de Planificación y el contrato conserva sus campos.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F24 en el [backlog](README.md).
