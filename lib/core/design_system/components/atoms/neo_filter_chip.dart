import 'package:flutter/material.dart';

import '../../theme/saveup_colors.dart';
import '../../tokens/app_density.dart';
import '../../tokens/app_radii.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';
import 'neo_surface.dart';

/// Chip de filtro con icono, estado activo y acción de quitar.
///
/// El chip siempre ocupa al menos 48 dp de alto; el botón de quitar tiene un
/// target de 48 × 48 dp dentro del mismo alto.
class NeoFilterChip extends StatelessWidget {
  const NeoFilterChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
    this.onRemove,
    this.removeTooltip = 'Quitar filtro',
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final Color foreground = selected ? colors.onAccentSurface : colors.ink;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: NeoSurface(
        density: AppDensity.table,
        radius: AppRadii.pillAll,
        color: selected ? colors.primary : colors.surface,
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: onRemove == null ? AppSpacing.md : 0,
        ),
        onTap: onTap,
        textColor: foreground,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.text(
                  size: 13,
                  weight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: removeTooltip,
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 16),
                color: foreground,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
