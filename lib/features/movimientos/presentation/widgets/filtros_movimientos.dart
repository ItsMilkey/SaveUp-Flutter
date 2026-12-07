import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';

/// Opción de una hoja de filtro.
class OpcionFiltro<T> {
  const OpcionFiltro({
    required this.label,
    required this.valor,
    this.leading,
  });

  final String label;
  final T valor;
  final Widget? leading;
}

/// Resultado de una hoja de filtro.
///
/// Envuelve el valor para distinguir «se eligió todas» (`valor == null`) de
/// «se cerró la hoja sin elegir» (resultado `null`).
class SeleccionFiltro<T> {
  const SeleccionFiltro(this.valor);

  final T valor;
}

/// Hoja inferior con una lista de opciones de filtro.
///
/// Comparten esta hoja el filtro por categoría y el filtro por tipo: ambas
/// usan 48 dp por fila y respetan el text scaling.
Future<SeleccionFiltro<T>?> showFiltroOpciones<T>(
  BuildContext context, {
  required String titulo,
  required List<OpcionFiltro<T>> opciones,
  required T seleccionada,
}) {
  return showModalBottomSheet<SeleccionFiltro<T>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _HojaFiltro<T>(
      titulo: titulo,
      opciones: opciones,
      seleccionada: seleccionada,
    ),
  );
}

class _HojaFiltro<T> extends StatelessWidget {
  const _HojaFiltro({
    required this.titulo,
    required this.opciones,
    required this.seleccionada,
  });

  final String titulo;
  final List<OpcionFiltro<T>> opciones;
  final T seleccionada;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(titulo, style: theme.textTheme.titleLarge),
                ),
                NeoIconButton(
                  icon: Icons.close,
                  tooltip: 'Cerrar',
                  variant: NeoIconButtonVariant.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              children: <Widget>[
                for (final OpcionFiltro<T> opcion in opciones)
                  _Opcion(
                    label: opcion.label,
                    leading: opcion.leading,
                    seleccionada: seleccionada == opcion.valor,
                    onTap: () => Navigator.of(
                      context,
                    ).pop(SeleccionFiltro<T>(opcion.valor)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.label,
    required this.leading,
    required this.seleccionada,
    required this.onTap,
  });

  final String label;
  final Widget? leading;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  leading!,
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: seleccionada
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (seleccionada) Icon(Icons.check, size: 18, color: colors.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
