import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/design_system/design_system.dart';
import 'package:saveup_app/core/time/business_month.dart';
import 'package:saveup_app/features/analitica/domain/analitica.dart';
import 'package:saveup_app/features/analitica/presentation/widgets/barras_mensuales_card.dart';
import 'package:saveup_app/features/analitica/presentation/widgets/reparto_por_tipo_card.dart';
import 'package:saveup_app/features/analitica/presentation/widgets/top_categorias_card.dart';
import 'package:saveup_app/features/analitica/presentation/widgets/torta_gastos_card.dart';
import 'package:saveup_app/features/presupuesto/domain/plan_calculo.dart';

import '../../support/load_app_fonts.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: SaveUpTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: child,
      ),
    ),
  );
}

GastoCategoria _categoria({
  required String codigo,
  required String nombre,
  required String monto,
  required String porcentaje,
  String? colorHex,
}) {
  return GastoCategoria(
    codigo: codigo,
    nombre: nombre,
    monto: Decimal.parse(monto),
    porcentaje: Decimal.parse(porcentaje),
    colorHex: colorHex,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('torta muestra total, porciones y leyenda', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _wrap(
        TortaGastosCard(
          total: Decimal.parse('100000'),
          categorias: <GastoCategoria>[
            _categoria(
              codigo: 'ALIMENTACION_BASE',
              nombre: 'Alimentación Básica',
              monto: '60000',
              porcentaje: '60',
              colorHex: '#FF8A3D',
            ),
            _categoria(
              codigo: 'OCIO',
              nombre: 'Ocio',
              monto: '40000',
              porcentaje: '40',
            ),
          ],
        ),
      ),
    );

    expect(find.text('Gastos por categoría'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Alimentación Básica'), findsOneWidget);
    expect(find.text('Ocio'), findsOneWidget);
    expect(find.text('60.0 %'), findsOneWidget);
    expect(find.text('40.0 %'), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);

    final Finder grafico = find.byType(PieChart);
    await tester.tapAt(tester.getCenter(grafico) - const Offset(80, 0));
    await tester.pump();
    final PieChartData seleccionado = tester.widget<PieChart>(grafico).data;
    expect(
      seleccionado.sections[1].radius,
      greaterThan(seleccionado.sections[0].radius),
    );
    expect(seleccionado.sections[1].borderSide.width, 3);

    final SemanticsHandle semantics = tester.ensureSemantics();
    try {
      expect(
        tester.getSemantics(find.bySemanticsLabel('Ocio, 40.0 %, \$40.000')),
        matchesSemantics(
          label: 'Ocio, 40.0 %, \$40.000',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Alimentación Básica, 60.0 %, \$60.000'),
        ),
        matchesSemantics(
          label: 'Alimentación Básica, 60.0 %, \$60.000',
          isButton: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('barras muestran meses y leyenda', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    PeriodoTendencia periodo = PeriodoTendencia.ultimoMes;
    final historial = [
      for (final mes in [6, 8, 10, 11])
        PuntoMensual(
          mes: BusinessMonth(2026, mes),
          ingresos: Decimal.parse('900000'),
          gastos: Decimal.parse('500000'),
          ahorro: Decimal.parse('100000'),
        ),
    ];
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (_, actualizar) => BarrasMensualesCard(
            historial: historial,
            mesFinal: const BusinessMonth(2026, 11),
            periodo: periodo,
            onPeriodoChanged: (nuevo) => actualizar(() => periodo = nuevo),
          ),
        ),
      ),
    );

    final Finder ampliar = find.widgetWithIcon(
      NeoIconButton,
      Icons.chevron_left,
    );
    final Finder reducir = find.widgetWithIcon(
      NeoIconButton,
      Icons.chevron_right,
    );
    expect(find.text('Último mes'), findsOneWidget);
    expect(tester.widget<NeoIconButton>(reducir).onPressed, isNull);
    expect(find.text('Monto (CLP)'), findsOneWidget);
    expect(find.text('Ingresos, gastos y ahorro'), findsNothing);
    expect(find.text('Ingresos'), findsOneWidget);
    expect(find.text('Gastos'), findsOneWidget);
    expect(find.text('Ahorro'), findsOneWidget);
    expect(find.text('oct'), findsNothing);
    expect(find.text('nov'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);

    await tester.tap(ampliar);
    await tester.pumpAndSettle();
    expect(find.text('Últimos 3 meses'), findsOneWidget);
    expect(find.text('ago'), findsNothing);
    expect(find.text('oct'), findsOneWidget);
    expect(
      tester.getCenter(find.text('oct')).dx,
      lessThan(tester.getCenter(find.text('nov')).dx),
    );

    await tester.tap(ampliar);
    await tester.pumpAndSettle();
    expect(find.text('Últimos 6 meses'), findsOneWidget);
    expect(find.text('jun'), findsOneWidget);
    expect(tester.widget<NeoIconButton>(ampliar).onPressed, isNull);

    await tester.tap(reducir);
    await tester.pumpAndSettle();
    expect(find.text('Últimos 3 meses'), findsOneWidget);
  });

  testWidgets('reparto por tipo y top categorías listan montos', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        Column(
          children: <Widget>[
            RepartoPorTipoCard(
              tipos: <GastoPorTipo>[
                GastoPorTipo(
                  tipo: TipoPresupuesto.necesidad,
                  monto: Decimal.parse('400000'),
                  porcentaje: Decimal.parse('80'),
                ),
                GastoPorTipo(
                  tipo: TipoPresupuesto.deseo,
                  monto: Decimal.parse('100000'),
                  porcentaje: Decimal.parse('20'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            TopCategoriasCard(
              categorias: <GastoCategoria>[
                _categoria(
                  codigo: 'ALIMENTACION_BASE',
                  nombre: 'Alimentación Básica',
                  monto: '400000',
                  porcentaje: '80',
                ),
              ],
            ),
          ],
        ),
      ),
    );

    expect(find.text('Reparto por tipo'), findsOneWidget);
    expect(find.text('Necesidades'), findsOneWidget);
    expect(find.text('Deseos'), findsOneWidget);
    expect(find.textContaining('80.0 %'), findsWidgets);
    final Finder reparto = find.byType(RepartoPorTipoCard);
    final Finder porcentaje = find.descendant(
      of: reparto,
      matching: find.text('80.0 %'),
    );
    final Finder monto = find.descendant(
      of: reparto,
      matching: find.text(r'$400.000'),
    );
    expect(
      tester.getCenter(porcentaje).dx,
      lessThan(tester.getCenter(monto).dx),
    );
    expect(find.text('Top categorías'), findsOneWidget);
    expect(find.text('Alimentación Básica'), findsOneWidget);
  });
}
