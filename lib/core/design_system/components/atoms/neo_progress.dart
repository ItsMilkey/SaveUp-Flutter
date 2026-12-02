import 'package:flutter/material.dart';

import '../../theme/saveup_colors.dart';
import '../../tokens/app_borders.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radii.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// Tono semántico de la barra.
///
/// Es solo presentación: el estado (BAJO/CERCA/SOBRE) se calcula fuera del
/// design system, por multiplicación cruzada y con `Decimal` (ver
/// `EstadoEjecucion`). El componente únicamente decide el color.
enum NeoProgressTone { neutral, bajo, cerca, sobre }

/// Barra de progreso con pista bordeada y relleno sólido.
///
/// [value] es 0..1 y solo representa la posición visual: el dinero/porcentajes
/// se calculan fuera del design system con `Decimal`.
class NeoProgress extends StatelessWidget {
  const NeoProgress({
    super.key,
    required this.value,
    this.color,
    this.height = 10,
    this.label,
    this.trailingLabel,
    this.tone = NeoProgressTone.neutral,
    this.trackColor,
  });

  final double value;

  /// Color explícito del relleno. Si se indica, gana sobre [tone].
  final Color? color;
  final double height;

  /// Etiqueta de la izquierda (p. ej. «Bajo el plan»).
  final String? label;

  /// Texto alineado a la derecha (p. ej. «62 % gastado»).
  ///
  /// El texto llega ya formateado: el design system no calcula porcentajes.
  final String? trailingLabel;

  /// Tono semántico del relleno cuando [color] no se indica.
  final NeoProgressTone tone;

  /// Fondo de la pista; por defecto el surface del tema.
  final Color? trackColor;

  Color _toneColor(SaveUpColors colors) => switch (tone) {
    NeoProgressTone.neutral => AppColors.yellow,
    NeoProgressTone.bajo => colors.success,
    NeoProgressTone.cerca => colors.warning,
    NeoProgressTone.sobre => colors.danger,
  };

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final Color fill = color ?? _toneColor(colors);
    final bool hasHeader = label != null || trailingLabel != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (hasHeader) ...<Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (label != null)
                Expanded(
                  child: Text(
                    label!,
                    style: AppTypography.text(
                      size: 12,
                      weight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                ),
              if (label == null && trailingLabel != null) const Spacer(),
              if (trailingLabel != null)
                Padding(
                  padding: EdgeInsets.only(
                    left: label == null ? 0 : AppSpacing.sm,
                  ),
                  child: Text(
                    trailingLabel!,
                    style: AppTypography.text(
                      size: 12,
                      weight: FontWeight.w700,
                      numeric: true,
                      color: colors.muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Container(
          height: height + 4,
          decoration: BoxDecoration(
            color: trackColor ?? colors.surface,
            borderRadius: AppRadii.pillAll,
            border: Border.all(color: colors.border, width: AppBorders.regular),
          ),
          child: ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              minHeight: height,
              backgroundColor: Colors.transparent,
              color: fill,
            ),
          ),
        ),
      ],
    );
  }
}
