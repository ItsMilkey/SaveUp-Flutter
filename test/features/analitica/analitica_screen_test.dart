import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/design_system/design_system.dart';
import 'package:saveup_app/core/errors/app_failure.dart';
import 'package:saveup_app/core/time/business_month.dart';
import 'package:saveup_app/features/analitica/presentation/screens/analitica_screen.dart';
import 'package:saveup_app/features/movimientos/data/dio_categorias_repository.dart';
import 'package:saveup_app/features/presupuesto/data/dio_plan_mensual_repository.dart';
import 'package:saveup_app/features/presupuesto/data/dio_presupuesto_repository.dart';
import 'package:saveup_app/features/presupuesto/domain/plan_mensual.dart';

import '../presupuesto/plan_fixtures.dart';
import '../presupuesto/presupuesto_fixtures.dart';

void main() {
  Future<void> montar(
    WidgetTester tester, {
    required FakePlanMensualRepository plan,
    FakePresupuestoRepository? presupuesto,
    FakeCategoriasRepository? categorias,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          planMensualRepositoryProvider.overrideWithValue(plan),
          presupuestoRepositoryProvider.overrideWithValue(
            presupuesto ?? FakePresupuestoRepository(),
          ),
          categoriasRepositoryProvider.overrideWithValue(
            categorias ?? FakeCategoriasRepository(),
          ),
        ],
        child: MaterialApp(
          theme: theme ?? SaveUpTheme.light(),
          home: const AnaliticaScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sin movimientos muestra el estado vacío y cambia de mes', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository plan = FakePlanMensualRepository(
      plan: planDePrueba(ingresoReferencia: d('1000000')),
    );

    // La pantalla abre en el mes de negocio actual: se calcula, no se fija,
    // para que la prueba no caduque al cambiar de mes.
    final BusinessMonth mesActual = BusinessMonth.fromInstant(DateTime.now());
    final BusinessMonth mesSiguiente = BusinessMonth(
      mesActual.month == 12 ? mesActual.year + 1 : mesActual.year,
      mesActual.month == 12 ? 1 : mesActual.month + 1,
    );

    await montar(tester, plan: plan);

    expect(find.text('Sin movimientos'), findsOneWidget);
    expect(find.text(mesActual.toString()), findsOneWidget);

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pumpAndSettle();

    expect(plan.consultas, contains(mesSiguiente.toString()));
  });

  testWidgets('el tema oscuro monta sin excepciones', (
    WidgetTester tester,
  ) async {
    await montar(
      tester,
      plan: FakePlanMensualRepository(
        plan: planDePrueba(ingresoReferencia: d('1000000')),
      ),
      theme: SaveUpTheme.dark(),
    );

    expect(find.text('Sin movimientos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la ventana cambia localmente y se ancla al mes seleccionado', (
    tester,
  ) async {
    final BusinessMonth mes = BusinessMonth.fromInstant(DateTime.now());
    final DateTime anterior = DateTime(mes.year, mes.month - 1);
    final FakePresupuestoRepository presupuesto = FakePresupuestoRepository(
      historial: [historialDePrueba(anio: anterior.year, mes: anterior.month)],
    );
    final plan = FakePlanMensualRepository(plan: planDePrueba());
    await montar(tester, plan: plan, presupuesto: presupuesto);

    expect(find.text('Último mes'), findsOneWidget);
    expect(find.text('Sin historial de tendencia.'), findsOneWidget);
    final Finder ampliar = find.byTooltip('Ampliar periodo');
    await tester.ensureVisible(ampliar);
    await tester.tap(ampliar);
    await tester.pumpAndSettle();
    expect(find.text('Últimos 3 meses'), findsOneWidget);
    expect(find.text('Monto (CLP)'), findsOneWidget);
    expect(plan.consultas, hasLength(1));
    expect(presupuesto.llamadasHistorial, 1);

    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Últimos 3 meses'), findsOneWidget);
    expect(presupuesto.llamadasHistorial, 2);
    final Finder reducir = find.byTooltip('Reducir periodo');
    await tester.ensureVisible(reducir);
    await tester.tap(reducir);
    await tester.pumpAndSettle();
    expect(find.text('Sin historial de tendencia.'), findsNothing);
    expect(find.text('Monto (CLP)'), findsOneWidget);
    expect(presupuesto.llamadasHistorial, 2);
  });

  testWidgets('la falla del plan muestra reintento', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          planMensualRepositoryProvider.overrideWith(
            (Ref ref) => _PlanQueFalla(),
          ),
          presupuestoRepositoryProvider.overrideWithValue(
            FakePresupuestoRepository(),
          ),
          categoriasRepositoryProvider.overrideWithValue(
            FakeCategoriasRepository(),
          ),
        ],
        child: MaterialApp(
          theme: SaveUpTheme.light(),
          home: const AnaliticaScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reintentar'), findsOneWidget);
  });
}

class _PlanQueFalla implements PlanMensualRepository {
  @override
  Future<PlanMensual> obtener(
    String mes, {
    bool incluirReferencias = false,
  }) async {
    throw const ServerFailure();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
