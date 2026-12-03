import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config.dart';
import '../../../app/routes.dart';
import '../../../app/widgets/menu_lateral_button.dart';
import '../../../app/widgets/saludo_inicio.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/time/calendar_date.dart';
import '../domain/movimiento.dart';
import '../domain/movimiento_filtro.dart';
import '../domain/movimiento_tipo.dart';
import 'movimiento_labels.dart';
import 'movimientos_controller.dart';
import 'widgets/movimiento_fila.dart';

/// Listado completo de movimientos (`/movimientos`): saldo, filtros y lista
/// paginada. El Inicio real es `HomeScreen`.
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

  @override
  Widget build(BuildContext context) {
    final MovimientosState estado = ref.watch(movimientosProvider);

    return NeoScaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(movimientosProvider.notifier).refrescar(),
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
              actions: <Widget>[MenuLateralButton()],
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
                  const SaludoInicio(),
                  const SizedBox(height: AppSpacing.md),
                  _TarjetaSaldo(estado: estado),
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
        label: 'Nuevo movimiento',
        icon: Icons.add,
        onPressed: () async {
          final bool? guardado = await context.push<bool>(
            AppRoutes.nuevoMovimiento,
          );
          if (guardado ?? false) {
            await ref.read(movimientosProvider.notifier).refrescar();
          }
        },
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

/// Hero de saldo disponible: la pieza de mayor jerarquía del home.
class _TarjetaSaldo extends ConsumerWidget {
  const _TarjetaSaldo({required this.estado});

  final MovimientosState estado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final Decimal? saldo = estado.saldo;
    final bool negativo = saldo != null && saldo < Decimal.zero;

    final Widget content;
    if (estado.saldoError != null) {
      content = Row(
        children: <Widget>[
          Expanded(
            child: Text(
              failureMessage(estado.saldoError!),
              style: AppTypography.text(
                size: 14,
                weight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          NeoButton(
            label: 'Reintentar',
            variant: NeoButtonVariant.ghost,
            onPressed: () => ref.read(movimientosProvider.notifier).refrescar(),
          ),
        ],
      );
    } else if (estado.cargandoSaldo || saldo == null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LinearProgressIndicator(
            color: colors.ink,
            backgroundColor: colors.surface,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Consultando tu saldo…',
            style: AppTypography.text(
              size: 13,
              weight: FontWeight.w500,
              color: colors.ink,
            ),
          ),
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          NeoMoneyText(
            amount: saldo,
            size: NeoMoneySize.display,
            tone: NeoMoneyTone.onAccent,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Según los movimientos registrados.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.ink.withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return NeoSurface(
      density: AppDensity.hero,
      color: colors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: AppRadii.smAll,
                  border: Border.all(
                    color: colors.border,
                    width: AppBorders.regular,
                  ),
                ),
                child: Icon(
                  Icons.account_balance_wallet,
                  size: 22,
                  color: colors.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Saldo disponible',
                  style: AppTypography.text(
                    size: 17,
                    weight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: colors.ink,
                  ),
                ),
              ),
              if (negativo && estado.saldoError == null)
                NeoBadge(label: 'Saldo negativo', color: colors.danger),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          content,
        ],
      ),
    );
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

    return NeoSurface(
      density: AppDensity.list,
      color: colors.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.tune, size: 18, color: colors.ink),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Filtros',
                style: theme.textTheme.titleSmall?.copyWith(color: colors.ink),
              ),
              const Spacer(),
              Text(
                estado.inicializado
                    ? '${estado.totalItems} movimiento(s)'
                    : 'Cargando movimientos…',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.ink.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                icon: const Icon(Icons.event, size: 18),
                label: Text(
                  filtro.desde == null ? 'Desde' : 'Desde ${filtro.desde}',
                ),
                onPressed: () =>
                    _elegirFecha(context, controller, esDesde: true),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_available, size: 18),
                label: Text(
                  filtro.hasta == null ? 'Hasta' : 'Hasta ${filtro.hasta}',
                ),
                onPressed: () =>
                    _elegirFecha(context, controller, esDesde: false),
              ),
              DropdownButton<MovimientoTipo>(
                value: filtro.tipo,
                hint: Text(
                  'Todos los tipos',
                  style: AppTypography.text(
                    size: 14,
                    weight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                underline: const SizedBox.shrink(),
                dropdownColor: colors.surface,
                borderRadius: AppRadii.mdAll,
                iconEnabledColor: colors.ink,
                style: AppTypography.text(
                  size: 14,
                  weight: FontWeight.w600,
                  color: colors.ink,
                ),
                items: <DropdownMenuItem<MovimientoTipo>>[
                  for (final MovimientoTipo tipo in MovimientoTipo.todos)
                    DropdownMenuItem<MovimientoTipo>(
                      value: tipo,
                      child: Text(tipoMovimientoLabel(tipo)),
                    ),
                ],
                onChanged: controller.setTipo,
              ),
              if (estado.filtrosActivos)
                TextButton(
                  onPressed: controller.limpiarFiltros,
                  child: const Text('Limpiar'),
                ),
            ],
          ),
        ],
      ),
    );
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

