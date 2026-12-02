import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/design_system.dart';
import '../../features/account/presentation/eliminar_cuenta_dialog.dart';
import '../../features/auth/domain/auth_session.dart';
import '../../features/auth/domain/user_profile.dart';
import '../../features/auth/presentation/auth_controllers.dart';
import '../routes.dart';

/// Botón `≡` que abre el panel lateral de cuenta.
///
/// Vive en `app/` porque conoce la sesión, las rutas y el diálogo de
/// eliminación de cuenta; el panel (`NeoMenuPanel`) es solo presentación.
class MenuLateralButton extends ConsumerWidget {
  const MenuLateralButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AuthSession session = ref.watch(authSessionProvider);
    final UserProfile? user = session is SessionAuthenticated
        ? session.user
        : null;
    return NeoIconButton(
      icon: Icons.menu,
      tooltip: 'Menú',
      variant: NeoIconButtonVariant.secondary,
      onPressed: () => _abrir(context, ref, user),
    );
  }

  Future<void> _abrir(
    BuildContext context,
    WidgetRef ref,
    UserProfile? user,
  ) {
    return NeoMenuPanel.show(
      context,
      name: user?.fullName ?? 'Tu cuenta',
      email: user?.email ?? '',
      options: <NeoMenuOption>[
        NeoMenuOption(
          label: 'Colaboraciones',
          icon: Icons.people_alt_outlined,
          onTap: () => GoRouter.of(context).push(AppRoutes.colaboraciones),
        ),
        NeoMenuOption(
          label: 'Analítica',
          icon: Icons.insights_outlined,
          onTap: () => GoRouter.of(context).push(AppRoutes.analitica),
        ),
        NeoMenuOption(
          label: 'Reportes',
          icon: Icons.file_download_outlined,
          onTap: () => GoRouter.of(context).push(AppRoutes.reportes),
        ),
      ],
      settings: <NeoMenuOption>[
        NeoMenuOption(
          label: 'Tema',
          icon: Icons.palette_outlined,
          onTap: () => GoRouter.of(context).push(AppRoutes.apariencia),
        ),
        NeoMenuOption(
          label: 'Cambiar contraseña',
          icon: Icons.lock_outline,
          onTap: () => GoRouter.of(context).push(AppRoutes.cambiarContrasena),
        ),
        NeoMenuOption(
          label: 'Términos y privacidad',
          icon: Icons.description_outlined,
          onTap: () => GoRouter.of(context).push(AppRoutes.legales),
        ),
        if (kDebugMode)
          NeoMenuOption(
            label: 'Design System',
            icon: Icons.auto_awesome_outlined,
            onTap: () => GoRouter.of(context).push(AppRoutes.designSystem),
          ),
      ],
      destructive: <NeoMenuOption>[
        NeoMenuOption(
          label: 'Eliminar cuenta',
          icon: Icons.person_remove_outlined,
          onTap: () => EliminarCuentaDialog.show(context),
        ),
        NeoMenuOption(
          label: 'Cerrar sesión',
          icon: Icons.logout,
          onTap: () => ref.read(authSessionProvider.notifier).logout(),
        ),
      ],
    );
  }
}
