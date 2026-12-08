import 'package:flutter/material.dart';

import '../../theme/saveup_colors.dart';
import '../../tokens/app_borders.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_density.dart';
import '../../tokens/app_radii.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';
import '../atoms/neo_progress.dart';
import '../atoms/neo_surface.dart';

/// Tarjeta de resumen: icono, etiqueta, valor y barra opcional.
///
/// El valor llega como [Widget] para reutilizar `NeoMoneyText` (o texto simple)
/// sin que el design system conozca dinero ni porcentajes.
class NeoStatCard extends StatelessWidget {
  const NeoStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.accent = AppColors.yellow,
    this.progress,
    this.onTap,
    this.density = AppDensity.section,
  });

  final String label;
  final Widget value;
  final IconData? icon;
  final Color accent;

  /// Barra opcional ya construida por el llamador (valor y tono incluidos).
  final NeoProgress? progress;
  final VoidCallback? onTap;
  final AppDensity density;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return NeoSurface(
      density: density,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: AppRadii.smAll,
                    border: Border.all(
                      color: colors.border,
                      width: AppBorders.regular,
                    ),
                  ),
                  child: Icon(icon, size: 20, color: colors.onAccentSurface),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: AppTypography.label(size: 11, color: colors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          value,
          if (progress != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            progress!,
          ],
        ],
      ),
    );
  }
}
