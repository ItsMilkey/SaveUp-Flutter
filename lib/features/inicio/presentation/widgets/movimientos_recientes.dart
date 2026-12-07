import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../movimientos/domain/movimiento.dart';
import '../../../movimientos/presentation/movimientos_controller.dart';
import '../../../movimientos/presentation/widgets/movimiento_fila.dart';

/// Movimientos recientes de Inicio: los primeros de la página 0 y «Ver todos».
///
/// No hace una petición propia: reutiliza `movimientosProvider`, compartido con
/// la pantalla de Movimientos.
class MovimientosRecientes extends ConsumerWidget {
  const MovimientosRecientes({super.key, required this.estado});

  final MovimientosState estado;

  /// Cuántas filas se muestran antes de mandar a la lista completa.
  static const int maximo = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MovimientosController controller = ref.read(
      movimientosProvider.notifier,
    );
    final List<Movimiento> items = estado.items
        .take(maximo)
        .toList(growable: false);

    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return NeoSurface(
      color: colors.movementPanel,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.start,
            spacing: AppSpacing.sm,
            children: <Widget>[
              Text(
                'Movimientos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => context.push<void>(AppRoutes.movimientos),
                child: const Text('Ver todos'),
              ),
            ],
          ),
          if (!estado.inicializado || estado.cargandoPagina)
            const NeoLoading(message: 'Cargando movimientos…', rows: 2)
          else if (estado.errorPagina != null)
            NeoErrorState(
              message: failureMessage(estado.errorPagina!),
              onRetry: controller.refrescar,
            )
          else if (items.isEmpty)
            const _SinMovimientosRecientes()
          else
            for (final Movimiento movimiento in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: MovimientoFila(movimiento: movimiento),
              ),
        ],
      ),
    );
  }
}

class _SinMovimientosRecientes extends StatelessWidget {
  const _SinMovimientosRecientes();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    return NeoSurface(
      density: AppDensity.list,
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: AppRadii.smAll,
              border: Border.all(color: colors.border, width: AppBorders.thin),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 20,
              color: colors.ink,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Sin movimientos', style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  'Aún no registras movimientos.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
