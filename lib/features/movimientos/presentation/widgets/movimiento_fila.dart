import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/time_zones.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import '../../domain/movimiento.dart';
import '../../domain/movimiento_tipo.dart';
import '../movimiento_labels.dart';
import '../movimientos_controller.dart';

/// Solo los movimientos generales son editables/eliminables (el backend
/// responde 409 para deudas, metas o abonos automáticos).
bool movimientoEditable(Movimiento movimiento) =>
    movimiento.tipo == MovimientoTipo.ingresoGeneral ||
    movimiento.tipo == MovimientoTipo.gastoGeneral;

/// Fecha del movimiento en la zona del negocio (`America/Santiago`).
String fechaLocalMovimiento(DateTime instant) {
  final tz.TZDateTime local = tz.TZDateTime.from(instant, businessTimeZone);
  return _fechaVisible.format(local);
}

final DateFormat _fechaVisible = DateFormat('dd-MM-yyyy');

/// Fila de movimiento con swipe para eliminar y tap para editar.
///
/// La comparten Inicio (recientes) y Movimientos (lista paginada); el estado y
/// las acciones viven en `movimientosProvider`.
class MovimientoFila extends ConsumerWidget {
  const MovimientoFila({super.key, required this.movimiento});

  final Movimiento movimiento;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool editable = movimientoEditable(movimiento);
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final bool negativo = movimiento.monto < Decimal.zero;

    return Dismissible(
      key: ValueKey<String>('movimiento-${movimiento.id}'),
      direction: editable ? DismissDirection.endToStart : DismissDirection.none,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: AppRadii.mdAll,
        ),
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onError),
      ),
      confirmDismiss: (_) => _confirmarEliminar(context, ref),
      child: _MovimientoTile(
        movimiento: movimiento,
        negativo: negativo,
        colors: colors,
        onTap: editable ? () => _abrirEdicion(context, ref) : null,
      ),
    );
  }

  Future<void> _abrirEdicion(BuildContext context, WidgetRef ref) async {
    final Object? resultado = await context.push<Object?>(
      AppRoutes.editarMovimiento,
      extra: movimiento,
    );
    if (resultado is Movimiento) {
      ref
          .read(movimientosProvider.notifier)
          .aplicarMovimientoActualizado(resultado);
      ref.invalidate(resumenMesProvider);
    }
  }

  Future<bool> _confirmarEliminar(BuildContext context, WidgetRef ref) async {
    final bool? confirmado = await NeoConfirmDialog.show(
      context,
      title: '¿Eliminar movimiento?',
      message:
          '"${movimiento.descripcion}" por '
          '${Money.formatClp(movimiento.monto)}. Esta acción no se puede '
          'deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (confirmado != true) {
      return false;
    }

    final AppFailure? failure = await ref
        .read(movimientosProvider.notifier)
        .eliminarMovimiento(movimiento);
    if (failure != null && context.mounted) {
      NeoSnackbar.show(
        context,
        failureMessage(failure),
        tone: NeoSnackbarTone.danger,
      );
      return false;
    }
    ref.invalidate(resumenMesProvider);
    return true;
  }
}

class _MovimientoTile extends StatelessWidget {
  const _MovimientoTile({
    required this.movimiento,
    required this.negativo,
    required this.colors,
    this.onTap,
  });

  final Movimiento movimiento;
  final bool negativo;
  final SaveUpColors colors;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String categoria =
        movimiento.categoria?.nombre ?? tipoMovimientoLabel(movimiento.tipo);
    final Color tone = negativo ? colors.negativeText : colors.positiveText;

    return NeoListItem(
      density: AppDensity.list,
      onTap: onTap,
      accent: tone,
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: colors.surfaceAlt,
          borderRadius: AppRadii.smAll,
          border: Border.all(color: colors.border, width: AppBorders.thin),
        ),
        child: Icon(
          negativo ? Icons.south_east : Icons.north_east,
          size: 18,
          color: tone,
        ),
      ),
      title: movimiento.descripcion,
      subtitle:
          '${fechaLocalMovimiento(movimiento.fecha)} · $categoria',
      trailing: NeoMoneyText(
        amount: movimiento.monto,
        size: NeoMoneySize.title,
        tone: negativo ? NeoMoneyTone.expense : NeoMoneyTone.income,
      ),
    );
  }
}
