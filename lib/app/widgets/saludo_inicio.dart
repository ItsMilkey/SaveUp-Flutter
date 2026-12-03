import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/design_system/design_system.dart';
import '../../features/auth/domain/auth_session.dart';
import '../../features/auth/presentation/auth_controllers.dart';

/// Saludo personalizado sobre la tarjeta de saldo.
///
/// Lo comparten Inicio y Movimientos; el nombre sale de la sesión activa.
class SaludoInicio extends ConsumerWidget {
  const SaludoInicio({super.key});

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
        children: <InlineSpan>[
          TextSpan(
            text: '¡Hola, ',
            style: AppTypography.display(size: 26, color: colors.ink),
          ),
          TextSpan(
            text: nombre,
            style: AppTypography.display(size: 26, color: colors.tertiary),
          ),
          TextSpan(
            text: '!',
            style: AppTypography.display(size: 26, color: colors.ink),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
