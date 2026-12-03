import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../movimientos/presentation/movimientos_controller.dart';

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
    final bool negativo = saldo != null && saldo < Decimal.zero;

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
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          NeoMoneyText(
            amount: saldo,
            size: NeoMoneySize.display,
            tone: NeoMoneyTone.onAccent,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Según los movimientos registrados.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.ink.withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return NeoSurface(
      density: AppDensity.hero,
      color: colors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: AppRadii.smAll,
                  border: Border.all(
                    color: colors.border,
                    width: AppBorders.regular,
                  ),
                ),
                child: Icon(
                  Icons.account_balance_wallet,
                  size: 22,
                  color: colors.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Saldo total',
                  style: AppTypography.text(
                    size: 17,
                    weight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: colors.ink,
                  ),
                ),
              ),
              if (negativo && estado.saldoError == null)
                NeoBadge(label: 'Saldo negativo', color: colors.danger),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          content,
        ],
      ),
    );
  }
}
