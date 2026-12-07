import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/design_system/design_system.dart';
import '../features/inicio/presentation/widgets/home_panel_frame.dart';
import 'routes.dart';

/// Shell de navegación principal:
/// Inicio · Deudas · Plan · Presupuesto · Metas.
///
/// El menú de cuenta ya no es un destino: vive en el botón `≡` de cada raíz
/// (ver `MenuLateralButton`).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const List<NeoBottomDestination> _destinations =
      <NeoBottomDestination>[
        NeoBottomDestination(
          label: 'Inicio',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home,
        ),
        NeoBottomDestination(
          label: 'Deudas',
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet,
        ),
        NeoBottomDestination(
          label: 'Plan',
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month,
        ),
        NeoBottomDestination(
          label: 'Presupuesto',
          icon: Icons.pie_chart_outline,
          selectedIcon: Icons.pie_chart,
        ),
        NeoBottomDestination(
          label: 'Metas',
          icon: Icons.savings_outlined,
          selectedIcon: Icons.savings,
        ),
      ];

  static const List<String> _rutas = <String>[
    AppRoutes.home,
    AppRoutes.deudas,
    AppRoutes.plan,
    AppRoutes.presupuestoConfiguracion,
    AppRoutes.metas,
  ];

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final bool isHome = location == AppRoutes.home;
    final Widget navigation = NeoBottomNav(
      destinations: _destinations,
      selectedIndex: _indicePara(location),
      onSelected: (int index) => GoRouter.of(context).go(_rutas[index]),
    );
    return NeoScaffold(
      backgroundColor: isHome ? colors.dashboardHeader : null,
      body: child,
      bottomNavigationBar: isHome
          ? HomePanelFrame(bottom: true, child: navigation)
          : navigation,
    );
  }

  int _indicePara(String location) {
    if (location.startsWith(AppRoutes.deudas)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.plan)) {
      return 2;
    }
    if (location.startsWith(AppRoutes.presupuestoConfiguracion)) {
      return 3;
    }
    if (location.startsWith(AppRoutes.metas)) {
      return 4;
    }
    // Inicio y la lista completa de movimientos comparten el destino Inicio.
    return 0;
  }
}
