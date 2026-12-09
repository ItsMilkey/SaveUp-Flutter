import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/business_month.dart';
import '../../domain/plan_calculo.dart';
import '../../domain/plan_mensual.dart';
import '../controllers/plan_mensual_controller.dart';
import '../plan_labels.dart';
import 'partida_pago_dialog.dart';

/// Slider de monto de una partida del plan.
///
/// - `onChange`: recalcula localmente vía [PlanMensualController.moverPartida],
///   sin HTTP.
/// - `onChangeEnd`: [PlanMensualController.soltar] envía el lote atómico.
/// - Las partidas de deuda muestran el estado de la cuota y llevan al detalle
///   de la deuda para pagar.
/// - Partidas generales del mes actual: botón **Pagar** que registra un
///   `GASTO_GENERAL` imputado a la partida. Al cubrir el plan, el slider se
///   congela, la tarjeta cambia a verde y el botón pasa a **Pagado**.
class PartidaMontoSlider extends ConsumerWidget {
  const PartidaMontoSlider({
    super.key,
    required this.partidaId,
    this.onEditar,
    this.onEliminar,
    this.color,
  });

  final int partidaId;
  final VoidCallback? onEditar;
  final VoidCallback? onEliminar;

  /// Fondo de color del grupo; `null` = papel.
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlanMensualState estado = ref.watch(planMensualProvider);
    final PlanMensual? plan = estado.plan;
    if (plan == null) {
      return const SizedBox.shrink();
    }
    final PartidaPlan? partida = plan.partida(partidaId);
    if (partida == null) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final bool esDeuda = partida.vinculadaADeuda;
    final bool mesActual =
        plan.mes == BusinessMonth.fromInstant(DateTime.now()).toString();
    final bool tieneUso = partida.real > Decimal.zero;
    final bool pagada =
        !esDeuda &&
        tieneUso &&
        (partida.montoPlanificado <= Decimal.zero ||
            partida.real >= partida.montoPlanificado);

    // Pagado: la tarjeta pasa a verde (el texto sigue en tinta).
    final Color? fondo = pagada ? colors.success : color;
    final TextTheme textTheme = fondo == null
        ? theme.textTheme
        : theme.textTheme.apply(
            bodyColor: colors.ink,
            displayColor: colors.ink,
          );

    if (esDeuda) {
      final EstadoCuota? cuota = partida.estadoCuota;
      return NeoSurface(
        density: AppDensity.list,
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _encabezadoPartida(partida, textTheme),
            Text(
              partida.deudaNombre == null
                  ? 'Deuda vinculada'
                  : 'Enlazada a ${partida.deudaNombre}',
              style: textTheme.titleSmall,
            ),
            if (cuota != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(estadoCuotaPlanLabel(cuota), style: textTheme.bodyMedium),
            ],
            if (partida.vinculoDesactualizado) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              const NeoErrorBand(
                message:
                    'El vínculo ya no calcula; se muestra el último monto.',
              ),
            ] else if (cuota == EstadoCuota.pendiente ||
                cuota == EstadoCuota.parcial) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              NeoButton(
                label: 'Pagar',
                icon: Icons.payments_outlined,
                expanded: true,
                onPressed: () async {
                  await context.push<void>(
                    AppRoutes.deudaDetalle(partida.deudaId!),
                  );
                  if (context.mounted) {
                    await ref
                        .read(planMensualProvider.notifier)
                        .cargar(plan.mes);
                  }
                },
              ),
            ],
          ],
        ),
      );
    }
    final Decimal limite = ref
        .read(planMensualProvider.notifier)
        .limiteSlider(partidaId);
    final double actual = partida.montoPlanificado.toDouble();
    // El Slider trabaja en double solo para la posición visual; el monto viaja
    // como Decimal redondeado a peso.
    final double maximo = limite.toDouble();
    final bool sliderInmovil = actual == 0 && limite <= Decimal.zero;

    return NeoSurface(
      density: AppDensity.list,
      color: fondo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _encabezadoPartida(partida, textTheme),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: fondo == null ? colors.primary : colors.ink,
              thumbColor: fondo == null ? colors.primary : colors.ink,
              inactiveTrackColor: fondo == null ? null : colors.surface,
            ),
            child: sliderInmovil
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Text('No hay remanente disponible para asignar.'),
                  )
                : Slider(
                    allowedInteraction: SliderInteraction.slideOnly,
                    value: actual.clamp(0, maximo),
                    max: maximo,
                    onChanged: pagada
                        ? null
                        : (double value) {
                            final Decimal solicitado = Decimal.parse(
                              value.round().toString(),
                            );
                            // El slider emite su posición inicial al tocarlo.
                            final Decimal? montoVigente = ref
                                .read(planMensualProvider)
                                .plan
                                ?.partida(partidaId)
                                ?.montoPlanificado;
                            if (solicitado == montoVigente?.round()) {
                              return;
                            }
                            ref
                                .read(planMensualProvider.notifier)
                                .moverPartida(
                                  partidaId,
                                  solicitado > limite ? limite : solicitado,
                                );
                          },
                    onChangeEnd: pagada
                        ? null
                        : (_) =>
                              ref.read(planMensualProvider.notifier).soltar(),
                  ),
          ),
          Text(
            'Has usado ${Money.formatClp(partida.real)} de '
            '${Money.formatClp(partida.montoPlanificado)}',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          NeoBadge(
            label: partida.diferencia < Decimal.zero
                ? 'Te pasaste por ${Money.formatClp(partida.diferencia.abs())}'
                : 'Te quedan ${Money.formatClp(partida.diferencia)}',
            color: colors.surface,
            textColor: theme.colorScheme.onSurface,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (mesActual)
            pagada
                ? _CartelPagado(textTheme: textTheme, colors: colors)
                : NeoButton(
                    label: 'Pagar',
                    icon: Icons.payments_outlined,
                    expanded: true,
                    onPressed: () => _pagar(context, ref),
                  )
          else
            Text(
              'Solo puedes registrar pagos del mes en curso.',
              style: textTheme.bodySmall?.copyWith(color: colors.muted),
            ),
        ],
      ),
    );
  }

  Widget _encabezadoPartida(PartidaPlan partida, TextTheme textTheme) {
    return Row(
      children: <Widget>[
        Expanded(child: Text(partida.nombre, style: textTheme.titleSmall)),
        const SizedBox(width: AppSpacing.xs),
        Text(
          Money.formatClp(partida.montoPlanificado),
          style: textTheme.titleSmall,
        ),
        if (onEditar != null || onEliminar != null)
          PopupMenuButton<VoidCallback>(
            tooltip: 'Acciones de ${partida.nombre}',
            icon: Icon(Icons.more_vert, color: textTheme.titleSmall?.color),
            onSelected: (VoidCallback accion) => accion(),
            itemBuilder: (_) => <PopupMenuEntry<VoidCallback>>[
              if (onEditar != null)
                PopupMenuItem(value: onEditar, child: const Text('Editar')),
              if (onEliminar != null)
                PopupMenuItem(value: onEliminar, child: const Text('Eliminar')),
            ],
          ),
      ],
    );
  }

  Future<void> _pagar(BuildContext context, WidgetRef ref) async {
    final PlanMensual? plan = ref.read(planMensualProvider).plan;
    final PartidaPlan? partida = plan?.partida(partidaId);
    if (partida == null) {
      return;
    }
    await PartidaPagoDialog.show(context, partida: partida);
  }
}

/// Reemplaza al botón cuando la partida ya cubrió su plan.
class _CartelPagado extends StatelessWidget {
  const _CartelPagado({required this.textTheme, required this.colors});

  final TextTheme textTheme;
  final SaveUpColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.pillAll,
        border: Border.all(color: colors.border, width: AppBorders.regular),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(Icons.check_circle_outline, size: 18, color: colors.ink),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'Pagado',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
