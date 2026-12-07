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
  const TarjetaSaldoTotal({super.key, required this.estado});

  final MovimientosState estado;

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
      final ResumenCalculado? resumen =
          ref.watch(resumenMesProvider).value?.calculo.resumen;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          NeoMoneyText(
            amount: saldo,
            size: NeoMoneySize.display,
            maxLines: null,
          ),
          if (resumen != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                NeoBadge(
                  label: 'Entradas · ${Money.formatClp(resumen.ingresoReal)}',
                  color: colors.success,
                ),
                NeoBadge(
                  label: 'Gastos · ${Money.formatClp(resumen.gastoRealTotal)}',
                  color: colors.danger,
                ),
              ],
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.account_balance_wallet, color: colors.ink),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Saldo total',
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
