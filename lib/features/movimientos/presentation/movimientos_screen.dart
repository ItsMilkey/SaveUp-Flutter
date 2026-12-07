import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/time/calendar_date.dart';
import '../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import '../domain/categoria.dart';
import '../domain/movimiento.dart';
import '../domain/movimiento_filtro.dart';
import '../domain/movimiento_tipo.dart';
import 'categoria_sugerencia_controller.dart';
import 'categoria_visual.dart';
import 'movimiento_labels.dart';
import 'movimientos_controller.dart';
import 'widgets/filtros_movimientos.dart';
import 'widgets/movimiento_fila.dart';
import 'widgets/nuevo_movimiento_footer.dart';
import 'widgets/tarjeta_balance_mes.dart';

/// Listado completo de movimientos (`/movimientos`): balance del mes, filtros
/// y lista paginada. El Inicio real es `HomeScreen`.
class MovimientosScreen extends ConsumerStatefulWidget {
  const MovimientosScreen({super.key});

  @override
  ConsumerState<MovimientosScreen> createState() => _MovimientosScreenState();
}

class _MovimientosScreenState extends ConsumerState<MovimientosScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(movimientosProvider.notifier).asegurarInicializado();
      }
    });
    _scroll.addListener(_alAcercarseAlFinal);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_alAcercarseAlFinal)
      ..dispose();
    super.dispose();
  }

  void _alAcercarseAlFinal() {
    if (!_scroll.hasClients) {
      return;
    }
    final double restante =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    if (restante < 400) {
      ref.read(movimientosProvider.notifier).cargarMas();
    }
  }

  Future<void> _refrescar() async {
    ref.invalidate(resumenMesProvider);
    try {
      await Future.wait<void>(<Future<void>>[
        ref.read(movimientosProvider.notifier).refrescar(),
        ref.read(resumenMesProvider.future),
      ]);
    } catch (_) {
      // El balance muestra su propio error; el gesto no se rompe.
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
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;

    return NeoScaffold(
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: NotificationListener<OverscrollNotification>(
          onNotification: (OverscrollNotification notification) {
            if (notification.depth == 0 && notification.overscroll > 0) {
              _alAcercarseAlFinal();
            }
            return false;
          },
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              NeoSliverAppBar(
                title: 'Movimientos',
                backgroundColor: colors.dashboardHeader,
                leading: BackButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.home);
                    }
                  },
                ),
                floating: true,
                snap: true,
                toolbarHeight: 64,
              ),
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                sliver: DecoratedSliver(
                  decoration: BoxDecoration(
                    color: colors.movementPanel,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(
                      color: colors.border,
                      width: AppBorders.regular,
                    ),
                  ),
                  sliver: SliverPadding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(<Widget>[
                        const TarjetaBalanceMes(),
                        const SizedBox(height: AppSpacing.sm),
                        _Filtros(estado: estado),
                        const SizedBox(height: AppSpacing.sm),
                        ..._contenido(context, estado),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NuevoMovimientoFooter(onPressed: _nuevoMovimiento),
    );
  }

  List<Widget> _contenido(BuildContext context, MovimientosState estado) {
    if (estado.cargandoPagina) {
      return const <Widget>[
        NeoLoading(message: 'Cargando movimientos…', rows: 3),
      ];
    }
    if (estado.errorPagina != null) {
      return <Widget>[
        NeoErrorState(
          message: failureMessage(estado.errorPagina!),
          onRetry: () => ref.read(movimientosProvider.notifier).refrescar(),
        ),
      ];
    }
    if (estado.vacio) {
      return <Widget>[
        _SinMovimientos(
          filtrosActivos: estado.filtrosActivos,
          onQuitarFiltros: () =>
              ref.read(movimientosProvider.notifier).limpiarFiltros(),
        ),
      ];
    }
    return <Widget>[
      for (final Movimiento movimiento in estado.items)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: MovimientoFila(movimiento: movimiento),
        ),
      if (estado.cargandoMas)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Center(child: CircularProgressIndicator.adaptive()),
        )
      else if (!estado.hayMas && estado.items.isNotEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('No hay más movimientos.'),
          ),
        ),
    ];
  }
}

class _Filtros extends ConsumerWidget {
  const _Filtros({required this.estado});

  final MovimientosState estado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final MovimientosController controller = ref.read(
      movimientosProvider.notifier,
    );
    final MovimientoFiltro filtro = estado.filtro;
    final AsyncValue<List<Categoria>> categorias = ref.watch(
      categoriasProvider,
    );
    final String? categoriaNombre = _nombreCategoria(
      categorias.value ?? const <Categoria>[],
      filtro.categoriaId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NeoSectionHeader(
          title: 'Filtrar por',
          action: Text(
            estado.inicializado
                ? '${estado.totalItems} movimiento(s)'
                : 'Cargando movimientos…',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        NeoSurface(
          padding: EdgeInsets.zero,
          radius: AppRadii.pillAll,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _FilterButton(
                    label: categoriaNombre ?? 'Categoría',
                    selected: filtro.categoriaId != null || filtro.tipo != null,
                    onPressed: () =>
                        _elegirCategoria(context, ref, controller, categorias),
                  ),
                ),
                const VerticalDivider(
                  width: AppBorders.thin,
                  thickness: AppBorders.thin,
                  indent: AppSpacing.sm,
                  endIndent: AppSpacing.sm,
                ),
                Expanded(
                  child: _FilterButton(
                    label: 'Fecha',
                    selected: filtro.desde != null || filtro.hasta != null,
                    onPressed: () => _elegirLimite(context, controller),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (estado.filtrosActivos)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: controller.limpiarFiltros,
              child: const Text('Limpiar'),
            ),
          ),
      ],
    );
  }

  /// Nombre de la categoría filtrada; `null` si no hay filtro o no cargó.
  static String? _nombreCategoria(List<Categoria> categorias, int? id) {
    if (id == null) {
      return null;
    }
    for (final Categoria categoria in categorias) {
      if (categoria.id == id) {
        return categoria.nombre;
      }
    }
    return null;
  }

  Future<void> _elegirCategoria(
    BuildContext context,
    WidgetRef ref,
    MovimientosController controller,
    AsyncValue<List<Categoria>> categorias,
  ) async {
    final List<Categoria> lista = categorias.value ?? const <Categoria>[];
    final SeleccionFiltro<({int? id, _CategoryAction action})>? seleccion =
        await showFiltroOpciones<({int? id, _CategoryAction action})>(
          context,
          titulo: 'Filtrar por categoría',
          seleccionada: (
            id: estado.filtro.categoriaId,
            action: _CategoryAction.select,
          ),
          opciones: <OpcionFiltro<({int? id, _CategoryAction action})>>[
            const OpcionFiltro(
              label: 'Todas las categorías',
              valor: (id: null, action: _CategoryAction.select),
            ),
            OpcionFiltro(
              label: estado.filtro.tipo == null
                  ? 'Todos los tipos'
                  : 'Tipo · ${tipoMovimientoLabel(estado.filtro.tipo!)}',
              leading: const Icon(Icons.swap_vert),
              valor: (id: null, action: _CategoryAction.type),
            ),
            for (final Categoria categoria in lista)
              OpcionFiltro(
                label: categoria.nombre,
                leading: IconoCategoria(categoria: categoria, size: 26),
                valor: (id: categoria.id, action: _CategoryAction.select),
              ),
            if (categorias.hasError)
              const OpcionFiltro(
                label: 'Reintentar categorías',
                valor: (id: null, action: _CategoryAction.retry),
              ),
          ],
        );
    if (seleccion == null || !context.mounted) {
      return;
    }
    switch (seleccion.valor.action) {
      case _CategoryAction.select:
        controller.setCategoria(seleccion.valor.id);
      case _CategoryAction.type:
        await _elegirTipo(context, controller);
      case _CategoryAction.retry:
        ref.invalidate(categoriasProvider);
    }
  }

  Future<void> _elegirTipo(
    BuildContext context,
    MovimientosController controller,
  ) async {
    final SeleccionFiltro<MovimientoTipo?>? seleccion =
        await showFiltroOpciones<MovimientoTipo?>(
          context,
          titulo: 'Filtrar por tipo',
          seleccionada: estado.filtro.tipo,
          opciones: <OpcionFiltro<MovimientoTipo?>>[
            OpcionFiltro<MovimientoTipo?>(
              label: 'Todos los tipos',
              leading: Icon(
                Icons.all_inclusive,
                size: 24,
                color: Theme.of(context).extension<SaveUpColors>()!.ink,
              ),
              valor: null,
            ),
            for (final MovimientoTipo tipo in MovimientoTipo.todos)
              OpcionFiltro<MovimientoTipo?>(
                label: tipoMovimientoLabel(tipo),
                valor: tipo,
              ),
          ],
        );
    if (seleccion != null) {
      controller.setTipo(seleccion.valor);
    }
  }

  Future<void> _elegirLimite(
    BuildContext context,
    MovimientosController controller,
  ) async {
    final MovimientoFiltro filtro = estado.filtro;
    final SeleccionFiltro<_DateOption?>? seleccion =
        await showFiltroOpciones<_DateOption?>(
          context,
          titulo: 'Filtrar por fecha',
          seleccionada: null,
          opciones: <OpcionFiltro<_DateOption?>>[
            OpcionFiltro(
              label: filtro.desde == null ? 'Desde' : 'Desde ${filtro.desde}',
              valor: _DateOption.start,
            ),
            OpcionFiltro(
              label: filtro.hasta == null ? 'Hasta' : 'Hasta ${filtro.hasta}',
              valor: _DateOption.end,
            ),
            if (filtro.desde != null)
              const OpcionFiltro(
                label: 'Quitar fecha desde',
                valor: _DateOption.clearStart,
              ),
            if (filtro.hasta != null)
              const OpcionFiltro(
                label: 'Quitar fecha hasta',
                valor: _DateOption.clearEnd,
              ),
          ],
        );
    if (!context.mounted) {
      return;
    }
    switch (seleccion?.valor) {
      case _DateOption.start:
        await _elegirFecha(context, controller, esDesde: true);
      case _DateOption.end:
        await _elegirFecha(context, controller, esDesde: false);
      case _DateOption.clearStart:
        controller.setDesde(null);
      case _DateOption.clearEnd:
        controller.setHasta(null);
      case null:
        break;
    }
  }

  Future<void> _elegirFecha(
    BuildContext context,
    MovimientosController controller, {
    required bool esDesde,
  }) async {
    final DateTime inicial = DateTime.now();
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2000),
      lastDate: DateTime(inicial.year + 1, 12, 31),
      helpText: esDesde ? 'Fecha desde' : 'Fecha hasta',
    );
    if (elegida == null) {
      return;
    }
    final CalendarDate fecha = CalendarDate(
      elegida.year,
      elegida.month,
      elegida.day,
    );
    if (esDesde) {
      controller.setDesde(fecha);
    } else {
      controller.setHasta(fecha);
    }
  }
}

enum _CategoryAction { select, type, retry }

enum _DateOption { start, end, clearStart, clearEnd }

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          foregroundColor: colors.ink,
          backgroundColor: selected
              ? colors.secondary.withValues(alpha: 0.25)
              : null,
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(child: Text(label, textAlign: TextAlign.center)),
            const SizedBox(width: AppSpacing.xs),
            const Icon(Icons.expand_more, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SinMovimientos extends StatelessWidget {
  const _SinMovimientos({
    required this.filtrosActivos,
    required this.onQuitarFiltros,
  });

  final bool filtrosActivos;
  final VoidCallback onQuitarFiltros;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    return NeoSurface(
      density: AppDensity.list,
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: AppRadii.smAll,
              border: Border.all(color: colors.border, width: AppBorders.thin),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 20,
              color: colors.ink,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Sin movimientos', style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  'No hay movimientos para estos filtros.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (filtrosActivos) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            TextButton(
              onPressed: onQuitarFiltros,
              child: const Text('Quitar filtros'),
            ),
          ],
        ],
      ),
    );
  }
}

