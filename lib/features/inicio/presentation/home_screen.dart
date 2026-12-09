import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config.dart';
import '../../../app/routes.dart';
import '../../../app/widgets/menu_lateral_button.dart';
import '../../../core/design_system/design_system.dart';
import '../../colaboraciones/presentation/actividad_controller.dart';
import '../../colaboraciones/presentation/widgets/actividad_bell_button.dart';
import '../../metas/presentation/controllers/metas_controller.dart';
import '../../movimientos/presentation/movimientos_controller.dart';
import '../../movimientos/presentation/widgets/nuevo_movimiento_footer.dart';
import '../../presupuesto/domain/plan_mensual.dart';
import '../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import 'widgets/home_panel_frame.dart';
import 'widgets/movimientos_recientes.dart';
import 'widgets/resumen_planificacion_card.dart';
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
  static const double _collapseDistance = AppSpacing.xxxl;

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
    ref.invalidate(actividadProvider);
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
        ref.read(actividadProvider.future),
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
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return NeoScaffold(
      backgroundColor: colors.dashboardHeader,
      extendBody: true,
      appBar: AppBar(
        title: Text(
          AppConfig.appName,
          style: AppTypography.display(size: 20, color: colors.ink),
        ),
        centerTitle: true,
        toolbarHeight: 64,
        backgroundColor: colors.dashboardHeader,
        scrolledUnderElevation: 0,
        actions: const <Widget>[ActividadBellButton(), MenuLateralButton()],
      ),
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverLayoutBuilder(
              builder: (BuildContext context, SliverConstraints constraints) {
                final double collapseOffset = reduceMotion
                    ? 0
                    : constraints.scrollOffset.clamp(0.0, _collapseDistance);
                final double expanded = reduceMotion
                    ? 0
                    : 1 - collapseOffset / _collapseDistance;
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md + collapseOffset,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SaludoInicio(fontSize: lerpDouble(14, 22, expanded)!),
                        const SizedBox(height: AppSpacing.sm),
                        TarjetaSaldoTotal(
                          estado: estado,
                          amountSize: lerpDouble(32, 48, expanded)!,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: HomePanelFrame(
                top: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: TarjetasResumen(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      MovimientosRecientes(estado: estado),
                      const SizedBox(height: AppSpacing.lg),
                      const ResumenPlanificacionCard(),
                    ],
                  ),
                ),
              ),
            ),
            SliverLayoutBuilder(
              builder: (BuildContext context, SliverConstraints constraints) {
                // Los estados con poco contenido también permiten plegar el saldo.
                final double minimumScroll = reduceMotion
                    ? 0
                    : _collapseDistance;
                // El último movimiento puede desplazarse por encima de ambos
                // controles, aunque el listado se pinte por debajo de ellos.
                final double controlsInset = MediaQuery.paddingOf(context)
                    .bottom;
                final double remaining =
                    (constraints.viewportMainAxisExtent +
                            minimumScroll -
                            constraints.precedingScrollExtent)
                        .clamp(controlsInset, double.infinity);
                return SliverToBoxAdapter(
                  child: HomePanelFrame(child: SizedBox(height: remaining)),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: NuevoMovimientoFooter(onPressed: _nuevoMovimiento),
      ),
    );
  }
}
