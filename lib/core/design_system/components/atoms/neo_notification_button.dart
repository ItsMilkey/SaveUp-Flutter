import 'package:flutter/material.dart';

import '../../theme/saveup_colors.dart';
import 'neo_badge.dart';
import 'neo_icon_button.dart';

/// Campana de notificaciones con badge numérico.
///
/// El conteo lo calcula el llamador (p. ej. eventos `accionRequerida || !leida`);
/// el componente solo lo muestra. Un conteo de 0 oculta el badge.
class NeoNotificationButton extends StatelessWidget {
  const NeoNotificationButton({
    super.key,
    required this.onPressed,
    this.count = 0,
    this.tooltip = 'Notificaciones',
  });

  final VoidCallback? onPressed;
  final int count;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final int pending = count < 0 ? 0 : count;
    final String badgeLabel = pending > 99 ? '99+' : '$pending';
    final String semantics = pending == 0
        ? tooltip
        : '$tooltip, $pending sin leer';
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        NeoIconButton(
          icon: Icons.notifications_none,
          tooltip: semantics,
          variant: NeoIconButtonVariant.secondary,
          onPressed: onPressed,
        ),
        if (pending > 0)
          Positioned(
            top: 0,
            right: 0,
            child: ExcludeSemantics(
              child: NeoBadge(
                label: badgeLabel,
                compact: true,
                color: colors.danger,
                textColor: colors.onDanger,
              ),
            ),
          ),
      ],
    );
  }
}
