import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../auth/domain/auth_session.dart';
import '../../../auth/presentation/auth_controllers.dart';

/// Saludo personalizado sobre el saldo de Inicio.
class SaludoInicio extends ConsumerWidget {
  const SaludoInicio({super.key, required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AuthSession session = ref.watch(authSessionProvider);
    if (session is! SessionAuthenticated) {
      return const SizedBox.shrink();
    }
    final String nombre = session.user.nombre.trim();
    if (nombre.isEmpty) {
      return const SizedBox.shrink();
    }
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return Text.rich(
      TextSpan(
        style: AppTypography.text(size: fontSize, color: colors.ink),
        children: <InlineSpan>[
          const TextSpan(text: '¡Hola, '),
          TextSpan(
            text: nombre,
            style: AppTypography.text(
              size: fontSize,
              color: colors.ink,
              weight: FontWeight.w700,
            ),
          ),
          const TextSpan(text: '!'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
