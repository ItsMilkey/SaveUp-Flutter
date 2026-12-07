import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';

/// Tramo del contorno continuo de Inicio entre el scroll y los pies fijos.
class HomePanelFrame extends StatelessWidget {
  const HomePanelFrame({
    super.key,
    required this.child,
    this.top = false,
    this.bottom = false,
  });

  final Widget child;
  final bool top;
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.border,
          borderRadius: BorderRadius.vertical(
            top: top ? const Radius.circular(AppRadii.xl) : Radius.zero,
            bottom: bottom ? const Radius.circular(AppRadii.xl) : Radius.zero,
          ),
          boxShadow: top
              ? <BoxShadow>[
                  BoxShadow(
                    color: theme.shadowColor.withValues(alpha: 0.32),
                    offset: const Offset(0, -AppSpacing.xs),
                    blurRadius: AppSpacing.md,
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppBorders.regular,
            top ? AppBorders.regular : 0,
            AppBorders.regular,
            bottom ? AppBorders.regular : 0,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceAlt,
              borderRadius: BorderRadius.vertical(
                top: top ? _innerRadius : Radius.zero,
                bottom: bottom ? _innerRadius : Radius.zero,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  static const Radius _innerRadius = Radius.circular(
    AppRadii.xl - AppBorders.regular,
  );
}
