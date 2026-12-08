import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';

/// Acción fija encima de la navegación, fuera del área desplazable.
class NuevoMovimientoFooter extends StatelessWidget {
  const NuevoMovimientoFooter({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Align(
        alignment: Alignment.centerRight,
        heightFactor: 1,
        child: NeoButton(
          label: 'Nuevo',
          icon: Icons.add,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
