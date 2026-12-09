# F25 — Crear una tarjeta plegable y un detalle compartido de la guía

## Objetivo

Crear una tarjeta plegable y un detalle compartido de la guía.

## Prerrequisito

P2 · [F23](F23-textos-planificacion.md), [F24](F24-distribucion-planificada.md), F6.

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Mostrar «Guía del presupuesto» como tarjeta plegable independiente con un resumen breve y una acción para abrir el detalle. Añadir un acceso desde Presupuesto a esa misma pantalla. Explicar cómo se compara la planificación con la guía guardada, identificando montos planificados y porcentajes sobre el ingreso de referencia. Presentar el contexto del mes al entrar desde Planificación y resolver los estados sin guía o sin ingreso utilizable según el contrato.

## Pruebas y criterios de aceptación

Ambos accesos abren el mismo detalle y Atrás devuelve a su origen. La tarjeta se despliega y pliega de forma independiente. Probar guía configurada, `guia: null` e ingreso ausente o cero. El detalle usa los datos del mes mostrado y carece de indicadores en puntos.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F25 en el [backlog](README.md).
