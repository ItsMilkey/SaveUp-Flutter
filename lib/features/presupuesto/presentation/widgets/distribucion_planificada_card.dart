import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/money/money.dart';
import '../../../auth/presentation/auth_controllers.dart';
import '../../../movimientos/domain/categoria.dart';
import '../../../movimientos/presentation/categoria_sugerencia_controller.dart';
import '../../../movimientos/presentation/categoria_visual.dart';
import '../../domain/plan_calculo.dart';
import '../../domain/plan_mensual.dart';

final _distribucionesAbiertasProvider =
    NotifierProvider<_DistribucionesAbiertas, Set<String>>(
      _DistribucionesAbiertas.new,
    );

class _DistribucionesAbiertas extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(authSessionProvider);
    return const <String>{};
  }

  void guardar(String mes, bool abierta) {
    final siguiente = <String>{...state};
    if (abierta) {
      siguiente.add(mes);
    } else {
      siguiente.remove(mes);
    }
    state = siguiente;
  }
}

/// Distribución de los montos asignados, con detalle por categoría.
class DistribucionPlanificadaCard extends ConsumerStatefulWidget {
  const DistribucionPlanificadaCard({super.key, required this.plan});

  final PlanMensual plan;

  @override
  ConsumerState<DistribucionPlanificadaCard> createState() =>
      _DistribucionPlanificadaCardState();
}

class _DistribucionPlanificadaCardState
    extends ConsumerState<DistribucionPlanificadaCard> {
  int? _categoriaSeleccionada;

  @override
  Widget build(BuildContext context) {
    final PlanCalculado calculo = widget.plan.calculo;
    final Decimal total = calculo.resumen.planificadoTotal;
    final List<CategoriaResultado> categorias =
        calculo.porCategoria
            .where((categoria) => categoria.planificado > Decimal.zero)
            .toList()
          ..sort((a, b) {
            final int monto = b.planificado.compareTo(a.planificado);
            return monto == 0 ? a.categoriaId.compareTo(b.categoriaId) : monto;
          });
    if (total <= Decimal.zero || categorias.isEmpty) {
      return _tarjetaPlegable(
        context,
        total: total,
        contenido: const Text(
          'Aún no hay montos planificados para distribuir.',
        ),
      );
    }

    final catalogo = ref.watch(categoriasProvider).value ?? const <Categoria>[];
    final porId = <int, Categoria>{
      for (final Categoria categoria in catalogo) categoria.id: categoria,
    };
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final colores = _asignarColores(categorias, porId, colors.chartPalette);
    String nombre(CategoriaResultado categoria) =>
        porId[categoria.categoriaId]?.nombre ?? categoria.codigo;
    final CategoriaResultado? seleccionada = categorias
        .where((categoria) => categoria.categoriaId == _categoriaSeleccionada)
        .firstOrNull;

    return _tarjetaPlegable(
      context,
      total: total,
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: SizedBox(
              height: 176,
              child: PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  centerSpaceRadius: 39,
                  sectionsSpace: 0,
                  sections: [
                    for (final categoria in categorias)
                      PieChartSectionData(
                        value: categoria.planificado.toDouble(),
                        color: colores[categoria.categoriaId]!,
                        radius: categoria == seleccionada ? 46 : 38,
                        showTitle: false,
                      ),
                  ],
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (event is! FlTapUpEvent) {
                        return;
                      }
                      final int? index =
                          response?.touchedSection?.touchedSectionIndex;
                      if (index == null ||
                          index < 0 ||
                          index >= categorias.length) {
                        return;
                      }
                      _seleccionar(categorias[index].categoriaId);
                    },
                  ),
                ),
                duration: Duration.zero,
              ),
            ),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final categoria in categorias)
                ChoiceChip(
                  avatar: CircleAvatar(
                    backgroundColor: colores[categoria.categoriaId],
                  ),
                  label: Text(
                    '${nombre(categoria)} · '
                    '${_porcentaje(categoria.planificado, total)}',
                  ),
                  selected: categoria == seleccionada,
                  onSelected: (_) => _seleccionar(categoria.categoriaId),
                ),
            ],
          ),
          if (seleccionada != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Text(
                '${nombre(seleccionada)}\n'
                'Planificado ${Money.formatClp(seleccionada.planificado)} '
                '(${_porcentaje(seleccionada.planificado, total)} del total)\n'
                'Gasto registrado ${Money.formatClp(seleccionada.real)}',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tarjetaPlegable(
    BuildContext context, {
    required Decimal total,
    required Widget contenido,
  }) {
    final String mes = widget.plan.mes;
    return NeoSurface(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: ref.watch(
          _distribucionesAbiertasProvider.select(
            (meses) => meses.contains(mes),
          ),
        ),
        onExpansionChanged: (abierta) => ref
            .read(_distribucionesAbiertasProvider.notifier)
            .guardar(mes, abierta),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          'Distribución por categoría',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        subtitle: Text('Total planificado ${Money.formatClp(total)}'),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [contenido],
      ),
    );
  }

  void _seleccionar(int id) {
    setState(() {
      _categoriaSeleccionada = _categoriaSeleccionada == id ? null : id;
    });
  }

  static Map<int, Color> _asignarColores(
    List<CategoriaResultado> categorias,
    Map<int, Categoria> catalogo,
    List<Color> paleta,
  ) {
    // Separar el orden visual (por monto) del orden de asignación de color.
    final ids = [for (final categoria in categorias) categoria.categoriaId]
      ..sort();
    final asignados = <int, Color>{};
    final usados = <Color>{};
    for (final id in ids) {
      final color = colorDeCatalogo(catalogo[id]);
      if (color != null && usados.add(color)) {
        asignados[id] = color;
      }
    }
    final disponibles = _coloresDeRespaldo(paleta).iterator;
    for (final id in ids.where((id) => !asignados.containsKey(id))) {
      do {
        disponibles.moveNext();
      } while (!usados.add(disponibles.current));
      asignados[id] = disponibles.current;
    }
    return asignados;
  }

  static Iterable<Color> _coloresDeRespaldo(List<Color> paleta) sync* {
    yield* paleta;
    // Espaciar los tonos y alternar luminosidad si se agota la paleta.
    for (int i = 0; ; i++) {
      yield HSLColor.fromAHSL(
        1,
        (i * 137.508) % 360,
        0.65,
        i.isEven ? 0.38 : 0.64,
      ).toColor();
    }
  }

  static String _porcentaje(Decimal monto, Decimal total) {
    final Decimal valor = (monto * Decimal.fromInt(100) / total)
        .toDecimal(scaleOnInfinitePrecision: 4)
        .round(scale: 1);
    return valor == Decimal.zero
        ? '< 0,1 %'
        : '${valor.toString().replaceAll('.', ',')} %';
  }
}
