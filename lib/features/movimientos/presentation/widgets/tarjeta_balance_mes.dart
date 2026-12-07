import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../../presupuesto/domain/plan_calculo.dart';
import '../../../presupuesto/domain/plan_mensual.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';

/// Avance del gasto del mes, listo para la barra.
class BalanceMes {
  const BalanceMes({
    required this.progreso,
    required this.porcentaje,
    required this.tone,
  });

  /// Posición visual 0..1 (se satura en 1 cuando el gasto supera el ingreso).
  final double progreso;

  /// Porcentaje ya redondeado (112 = 112 %).
  final Decimal porcentaje;

  /// Tono de la barra según los cortes 80 % y 100 % del plan.
  final NeoProgressTone tone;
}

/// `gasto / ingreso` con la regla de cortes del plan (D18).
///
/// Devuelve `null` cuando no hay ingreso del mes: sin ingreso no se dibuja la
/// barra. La comparación es por multiplicación cruzada con `Decimal`, nunca con
/// `double` sobre dinero.
BalanceMes? balanceDelMes({
  required Decimal gasto,
  required Decimal ingreso,
}) {
  if (ingreso <= Decimal.zero) {
    return null;
  }
  final Decimal cien = Decimal.fromInt(100);
  final Decimal ochenta = Decimal.fromInt(80);
  final NeoProgressTone tone;
  if (gasto * cien < ingreso * ochenta) {
    tone = NeoProgressTone.bajo;
  } else if (gasto > ingreso) {
    tone = NeoProgressTone.sobre;
  } else {
    tone = NeoProgressTone.cerca;
  }
  final double progreso = (gasto / ingreso)
      .toDecimal(scaleOnInfinitePrecision: 6)
      .toDouble()
      .clamp(0.0, 1.0);
  final Decimal porcentaje = (gasto * cien / ingreso)
      .toDecimal(scaleOnInfinitePrecision: 6)
      .round(scale: 0);
  return BalanceMes(progreso: progreso, porcentaje: porcentaje, tone: tone);
}

/// Balance del mes de Movimientos: gasto real sobre ingreso real.
///
/// Sin ingreso no hay barra (D18); se ofrece ir al Plan. El estado de error es
/// propio para no tumbar la lista de movimientos.
class TarjetaBalanceMes extends ConsumerWidget {
  const TarjetaBalanceMes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final AsyncValue<PlanMensual> resumen = ref.watch(resumenMesProvider);

    return resumen.when(
      loading: () => const NeoSurface(
        density: AppDensity.section,
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Text('Consultando el mes…'),
          ],
        ),
      ),
      error: (Object error, StackTrace _) => NeoSurface(
        density: AppDensity.section,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              failureMessage(
                error is AppFailure ? error : const UnknownFailure(),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            NeoButton(
              label: 'Reintentar',
              variant: NeoButtonVariant.ghost,
              onPressed: () => ref.invalidate(resumenMesProvider),
            ),
          ],
        ),
      ),
      data: (PlanMensual plan) {
        final ResumenCalculado resumen = plan.calculo.resumen;
        final BalanceMes? balance = balanceDelMes(
          gasto: resumen.gastoRealTotal,
          ingreso: resumen.ingresoReal,
        );

        return NeoSurface(
          density: AppDensity.section,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.secondary,
                      borderRadius: AppRadii.smAll,
                      border: Border.all(
                        color: colors.border,
                        width: AppBorders.regular,
                      ),
                    ),
                    child: Icon(
                      Icons.calendar_month_outlined,
                      size: 20,
                      color: colors.onAccentSurface,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Balance del mes',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: _Cifra(
                        label: 'Gastado',
                        amount: resumen.gastoRealTotal,
                        tone: NeoMoneyTone.expense,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _Cifra(
                        label: 'Disponible',
                        amount: resumen.disponibleReal,
                        tone: resumen.disponibleReal < Decimal.zero
                            ? NeoMoneyTone.expense
                            : NeoMoneyTone.income,
                      ),
                    ),
                  ],
                ),
              ),
              if (balance != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                NeoProgress(
                  value: balance.progreso,
                  tone: balance.tone,
                  label: 'de ${Money.formatClp(resumen.ingresoReal)}',
                  trailingLabel: '${balance.porcentaje} % gastado',
                ),
              ] else ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Sin ingresos este mes: registra uno o define tu plan para '
                  'ver el avance.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                NeoButton(
                  label: 'Ver plan',
                  variant: NeoButtonVariant.ghost,
                  onPressed: () => context.go(AppRoutes.plan),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra({
    required this.label,
    required this.amount,
    required this.tone,
  });

  final String label;
  final Decimal amount;
  final NeoMoneyTone tone;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: AppTypography.label(size: 11, color: colors.muted),
        ),
        const SizedBox(height: AppSpacing.xs),
        NeoMoneyText(amount: amount, size: NeoMoneySize.title, tone: tone),
      ],
    );
  }
}
