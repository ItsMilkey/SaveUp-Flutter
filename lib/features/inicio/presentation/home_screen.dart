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
import 'widgets/home_quick_access.dart';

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
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverLayoutBuilder(
              builder: (BuildContext context, SliverConstraints constraints) {
                final double progress =
                    (constraints.scrollOffset / _collapseDistance).clamp(
                      0.0,
                      1.0,
                    );
                final bool compact = progress >= 1;
                final Widget minimum = _HomeBalanceHeader(
                  estado: estado,
                  compact: true,
                  prototypes: true,
                );
                return SliverResizingHeader(
                  minExtentPrototype: minimum,
                  maxExtentPrototype: _HomeBalanceHeader(
                    estado: estado,
                    compact: false,
                    prototypes: true,
                    amountSize: reduceMotion ? 32 : 48,
                  ),
                  child: ColoredBox(
                    color: colors.dashboardHeader,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.bottomCenter,
                            maxHeight: double.infinity,
                            child: _HomeBalanceHeader(
                              estado: estado,
                              compact: compact,
                              amountSize: reduceMotion
                                  ? 32
                                  : lerpDouble(48, 32, progress)!,
                              greetingSize: reduceMotion
                                  ? 14
                                  : lerpDouble(22, 14, progress)!,
                            ),
                          ),
                        ),
                        Positioned(
                          top: MediaQuery.paddingOf(context).top,
                          left: 0,
                          right: 0,
                          height: 56,
                          child: Row(
                            mainAxisAlignment: compact
                                ? MainAxisAlignment.spaceBetween
                                : MainAxisAlignment.end,
                            children: const <Widget>[
                              ActividadBellButton(),
                              MenuLateralButton(),
                            ],
                          ),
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
                        child: HomeQuickAccess(),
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
                const double minimumScroll = _collapseDistance;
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

class _HomeBalanceHeader extends StatelessWidget {
  const _HomeBalanceHeader({
    required this.estado,
    required this.compact,
    this.prototypes = false,
    this.amountSize = 32,
    this.greetingSize = 22,
  });

  final MovimientosState estado;
  final bool compact;
  final bool prototypes;
  final double amountSize;
  final double greetingSize;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final Widget balance = TarjetaSaldoTotal(
      estado: estado,
      amountSize: amountSize,
      compact: compact,
      prototype: prototypes,
    );
    return SafeArea(
      bottom: false,
      child: compact
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: <Widget>[
                  const SizedBox(width: 52, height: 48),
                  Expanded(child: balance),
                  const SizedBox(width: 52, height: 48),
                ],
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 64,
                  child: prototypes
                      ? null
                      : Center(
                          child: Text(
                            AppConfig.appName,
                            style: AppTypography.display(
                              size: 20,
                              color: colors.ink,
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SaludoInicio(
                        fontSize: greetingSize,
                        prototype: prototypes,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      balance,
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
