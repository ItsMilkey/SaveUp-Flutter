import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config.dart';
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

    return NeoScaffold(
      body: RefreshIndicator(
        onRefresh: _refrescar,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            const NeoSliverAppBar(
              title: AppConfig.appName,
              brand: true,
              centerTitle: true,
              floating: true,
              snap: true,
              toolbarHeight: 64,
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxxl * 3,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate(<Widget>[
                  const TarjetaBalanceMes(),
                  const SizedBox(height: AppSpacing.lg),
                  _Filtros(estado: estado),
                  const SizedBox(height: AppSpacing.sm),
                  ..._contenido(context, estado),
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: NeoButton(
        label: 'Nuevo',
        icon: Icons.add,
        onPressed: _nuevoMovimiento,
      ),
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
      const NeoSectionHeader(title: 'Movimientos'),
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
              color: colors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            NeoFilterChip(
              icon: Icons.category_outlined,
              label: categoriaNombre ?? 'Categoría',
              selected: filtro.categoriaId != null,
              onTap: () =>
                  _elegirCategoria(context, ref, controller, categorias),
              onRemove: filtro.categoriaId == null
                  ? null
                  : () => controller.setCategoria(null),
              removeTooltip: 'Quitar categoría',
            ),
            NeoFilterChip(
              icon: Icons.event,
              label: filtro.desde == null ? 'Desde' : 'Desde ${filtro.desde}',
              selected: filtro.desde != null,
              onTap: () => _elegirFecha(context, controller, esDesde: true),
              onRemove: filtro.desde == null
                  ? null
                  : () => controller.setDesde(null),
              removeTooltip: 'Quitar fecha desde',
            ),
            NeoFilterChip(
              icon: Icons.event_available,
              label: filtro.hasta == null ? 'Hasta' : 'Hasta ${filtro.hasta}',
              selected: filtro.hasta != null,
              onTap: () => _elegirFecha(context, controller, esDesde: false),
              onRemove: filtro.hasta == null
                  ? null
                  : () => controller.setHasta(null),
              removeTooltip: 'Quitar fecha hasta',
            ),
            NeoFilterChip(
              icon: Icons.swap_vert,
              label: filtro.tipo == null
                  ? 'Todos los tipos'
                  : tipoMovimientoLabel(filtro.tipo!),
              selected: filtro.tipo != null,
              onTap: () => _elegirTipo(context, controller),
              onRemove: filtro.tipo == null
                  ? null
                  : () => controller.setTipo(null),
              removeTooltip: 'Quitar tipo',
            ),
            if (estado.filtrosActivos)
              TextButton(
                onPressed: controller.limpiarFiltros,
                child: const Text('Limpiar'),
              ),
          ],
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
    final List<Categoria>? lista = categorias.value;
    if (lista == null) {
      // Sin catálogo no hay nada que elegir: si falló, se reintenta la carga.
      if (categorias.hasError) {
        ref.invalidate(categoriasProvider);
      }
      return;
    }
    final SeleccionFiltro<int?>? seleccion = await showFiltroOpciones<int?>(
      context,
      titulo: 'Filtrar por categoría',
      seleccionada: estado.filtro.categoriaId,
      opciones: <OpcionFiltro<int?>>[
        OpcionFiltro<int?>(
          label: 'Todas las categorías',
          leading: Icon(
            Icons.category_outlined,
            size: 24,
            color: Theme.of(context).extension<SaveUpColors>()!.ink,
          ),
          valor: null,
        ),
        for (final Categoria categoria in lista)
          OpcionFiltro<int?>(
            label: categoria.nombre,
            leading: IconoCategoria(categoria: categoria, size: 26),
            valor: categoria.id,
          ),
      ],
    );
    if (seleccion != null) {
      controller.setCategoria(seleccion.valor);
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

