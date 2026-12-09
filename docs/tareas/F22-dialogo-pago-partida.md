# F22 — Mostrar el efecto de pagar una partida antes de confirmarlo

## Objetivo

Mostrar el efecto de pagar una partida antes de confirmarlo.

## Prerrequisito

P1 · [F21](F21-tarjeta-partida-manual.md).

## Lecturas previas

[Contexto de la app](../CONTEXT.md) · [Plan mensual](F6a-plan-mensual.md) · [Fórmulas del plan](../contrato/PLAN_FORMULAS.md) · [Guía de consumo](../contrato/CLIENTE_FLUTTER.md).

## Alcance

Usar el título «Pagar {nombre}» con un botón de información que abre «Al registrar un pago parcial o total de este plan, se verá reflejado en tus movimientos y saldo.» y permite cerrarlo por fuera o con un botón. Disponer Monto, Descripción, previsión y acciones Cancelar/Pagar. Actualizar «Te quedarán $X luego de este movimiento» al editar un monto válido. La previsión se refiere a la partida (`diferencia − monto`) y si la supera muestra el exceso. Reutilizar el registro de `GASTO_GENERAL` con `partidaId`.

## Pruebas y criterios de aceptación

Probar pago parcial, total, monto que supera lo planificado dentro de las reglas actuales, entrada inválida, cancelación y error. El mensaje se actualiza al escribir. Cerrar la ayuda mantiene abierto el formulario. Tras el éxito, comprobar un solo movimiento y la actualización del saldo y de la partida.

## Fuera de alcance

Cambios al contrato de API y a las fórmulas financieras.

## Entrega

Cambio Flutter verificado con `flutter analyze` y `flutter test`. Marcar F22 en el [backlog](README.md).
