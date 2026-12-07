import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';

/// Tramo de la superficie continua de Inicio entre el scroll y los pies fijos.
class HomePanelFrame extends StatelessWidget {
  const HomePanelFrame({
    super.key,
    required this.child,
    this.top = false,
  });

  final Widget child;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: top
            ? const BorderRadius.vertical(top: Radius.circular(AppRadii.xl))
            : BorderRadius.zero,
        boxShadow: top
            ? <BoxShadow>[
                BoxShadow(
                  color: theme.shadowColor.withValues(alpha: 0.16),
                  offset: const Offset(0, -AppSpacing.xs),
                  blurRadius: AppSpacing.md,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
