import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../auth/domain/auth_session.dart';
import '../../../auth/presentation/auth_controllers.dart';

/// Saludo personalizado sobre el saldo de Inicio.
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
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          TextSpan(
            text: nombre,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text: '!',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
