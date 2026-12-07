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
      child: top
          ? CustomPaint(
              foregroundPainter: _TopOutline(colors.border),
              child: child,
            )
          : child,
    );
  }
}

class _TopOutline extends CustomPainter {
  const _TopOutline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double inset = AppBorders.regular / 2;
    const double radius = AppRadii.xl;
    const Radius arc = Radius.circular(radius - inset);
    final Path outline = Path()
      ..moveTo(inset, radius)
      ..arcToPoint(const Offset(radius, inset), radius: arc)
      ..lineTo(size.width - radius, inset)
      ..arcToPoint(Offset(size.width - inset, radius), radius: arc);
    canvas.drawPath(
      outline,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppBorders.regular,
    );
  }

  @override
  bool shouldRepaint(_TopOutline oldDelegate) => oldDelegate.color != color;
}
