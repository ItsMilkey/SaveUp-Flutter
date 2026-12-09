import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../../movimientos/presentation/movimientos_controller.dart';
import '../../../presupuesto/domain/plan_calculo.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';

/// Hero de saldo total del Inicio.
///
/// El dato sale de `GET /saldos/me` a través de `movimientosProvider`, que
/// Inicio y Movimientos comparten.
class TarjetaSaldoTotal extends ConsumerWidget {
  const TarjetaSaldoTotal({
    super.key,
    required this.estado,
    required this.amountSize,
  });

  final MovimientosState estado;
  final double amountSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final Decimal? saldo = estado.saldo;

    final Widget content;
    if (estado.saldoError != null) {
      content = Row(
        children: <Widget>[
          Expanded(
            child: Text(
              failureMessage(estado.saldoError!),
              style: AppTypography.text(
                size: 14,
                weight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          NeoButton(
            label: 'Reintentar',
            variant: NeoButtonVariant.ghost,
            onPressed: () => ref.read(movimientosProvider.notifier).refrescar(),
          ),
        ],
      );
    } else if (estado.cargandoSaldo || saldo == null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LinearProgressIndicator(
            color: colors.ink,
            backgroundColor: colors.surface,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Consultando tu saldo…',
            style: AppTypography.text(
              size: 13,
              weight: FontWeight.w500,
              color: colors.ink,
            ),
          ),
        ],
      );
    } else {
      final estadoResumen = ref.watch(resumenMesProvider);
      final ResumenCalculado? resumen = estadoResumen.isLoading
          ? null
          : estadoResumen.asData?.value.calculo.resumen;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            Money.formatClp(saldo),
            textAlign: TextAlign.center,
            style: AppTypography.display(size: amountSize, color: colors.ink),
          ),
          if (resumen != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                _CashFlowBadge(
                  description: 'Entradas',
                  amount: resumen.ingresoReal,
                  icon: Icons.north_east,
                  iconColor: colors.positiveText,
                ),
                _CashFlowBadge(
                  description: 'Gastos',
                  amount: resumen.gastoRealTotal,
                  icon: Icons.south_east,
                  iconColor: colors.negativeText,
                ),
              ],
            ),
          ],
        ],
      );
    }

    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.account_balance_wallet, color: colors.ink),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                'Saldo total',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        content,
      ],
    );
  }
}

class _CashFlowBadge extends StatelessWidget {
  const _CashFlowBadge({
    required this.description,
    required this.amount,
    required this.icon,
    required this.iconColor,
  });

  final String description;
  final Decimal amount;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final String value = Money.formatClp(amount);
    return Tooltip(
      message: description,
      excludeFromSemantics: true,
      child: Semantics(
        label: '$description · $value',
        excludeSemantics: true,
        child: NeoBadge(
          label: value,
          icon: icon,
          iconColor: iconColor,
          color: colors.surface,
          textColor: colors.ink,
          compact: true,
        ),
      ),
    );
  }
}
