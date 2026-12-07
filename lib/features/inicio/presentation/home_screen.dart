import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config.dart';
import '../../../app/routes.dart';
import '../../../app/widgets/menu_lateral_button.dart';
import '../../../core/design_system/design_system.dart';
import '../../colaboraciones/presentation/widgets/actividad_bell_button.dart';
import '../../metas/presentation/controllers/metas_controller.dart';
import '../../movimientos/presentation/movimientos_controller.dart';
import '../../movimientos/presentation/widgets/nuevo_movimiento_footer.dart';
import '../../presupuesto/domain/plan_mensual.dart';
import '../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import 'widgets/movimientos_recientes.dart';
import 'widgets/saludo_inicio.dart';
import 'widgets/tarjeta_saldo_total.dart';
import 'widgets/tarjetas_resumen.dart';

/// Inicio real de la app (`/home`, D18).
///
/// Saludo, saldo total, resumen del mes (meta destacada + ingresos) y los
/// movimientos recientes. La lista completa vive en `/movimientos`.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(movimientosProvider.notifier).asegurarInicializado();
      }
    });
  }

  Future<void> _refrescar() async {
    ref.invalidate(resumenMesProvider);
    final Future<void> metas = ref.read(metasProvider.notifier).refrescar();
    final Future<void> movimientos = ref
        .read(movimientosProvider.notifier)
        .refrescar();
    final Future<PlanMensual> resumen = ref.read(resumenMesProvider.future);
    try {
      await Future.wait<Object?>(<Future<Object?>>[
        metas,
        movimientos,
        resumen,
      ]);
    } catch (_) {
      // Cada tarjeta muestra su propio error; el gesto de refresh no se rompe.
    }
  }

  Future<void> _nuevoMovimiento() async {
    final bool? guardado = await context.push<bool>(AppRoutes.nuevoMovimiento);
    if (guardado ?? false) {
      ref.invalidate(resumenMesProvider);
      await ref.read(movimientosProvider.notifier).refrescar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final MovimientosState estado = ref.watch(movimientosProvider);
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;

    return NeoScaffold(
      backgroundColor: colors.surfaceAlt,
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            NeoSliverAppBar(
              title: AppConfig.appName,
              brand: true,
              brandSize: 20,
              centerTitle: true,
              showDivider: false,
              floating: true,
              snap: true,
              toolbarHeight: 64,
              backgroundColor: colors.dashboardHeader,
              actions: const <Widget>[
                ActividadBellButton(),
                MenuLateralButton(),
              ],
            ),
            SliverToBoxAdapter(
              child: ColoredBox(
                color: colors.dashboardHeader,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SaludoInicio(),
                      const SizedBox(height: AppSpacing.md),
                      TarjetaSaldoTotal(estado: estado),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: AppRadii.xl,
                    child: ColoredBox(color: colors.dashboardHeader),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadii.xl),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: theme.shadowColor.withValues(alpha: 0.32),
                          offset: const Offset(0, -AppSpacing.xs),
                          blurRadius: AppSpacing.md,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const TarjetasResumen(),
                          const SizedBox(height: AppSpacing.md),
                          MovimientosRecientes(estado: estado),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NuevoMovimientoFooter(onPressed: _nuevoMovimiento),
    );
  }
}
