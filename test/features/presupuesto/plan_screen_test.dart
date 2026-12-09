import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:saveup_app/app/routes.dart';
import 'package:saveup_app/core/design_system/design_system.dart';
import 'package:saveup_app/features/movimientos/data/dio_categorias_repository.dart';
import 'package:saveup_app/features/movimientos/domain/categoria.dart';
import 'package:saveup_app/features/movimientos/domain/categorias_repository.dart';
import 'package:saveup_app/features/movimientos/domain/sugerencia_categoria.dart';
import 'package:saveup_app/features/movimientos/presentation/categoria_sugerencia_controller.dart';
import 'package:saveup_app/features/presupuesto/data/dio_plan_mensual_repository.dart';
import 'package:saveup_app/features/presupuesto/domain/plan_calculo.dart';
import 'package:saveup_app/features/presupuesto/domain/plan_mensual.dart';
import 'package:saveup_app/features/presupuesto/presentation/controllers/plan_mensual_controller.dart';
import 'package:saveup_app/features/presupuesto/presentation/screens/guia_presupuesto_screen.dart';
import 'package:saveup_app/features/presupuesto/presentation/screens/plan_screen.dart';
import 'package:saveup_app/features/presupuesto/presentation/widgets/distribucion_planificada_card.dart';

import 'plan_fixtures.dart';

class FakeCategoriasRepository implements CategoriasRepository {
  final List<String> sugerenciasSolicitadas = <String>[];

  @override
  Future<List<Categoria>> listar() async => const <Categoria>[
    Categoria(id: 4, codigo: 'VIVIENDA_SUMINISTROS', nombre: 'Vivienda'),
  ];

  @override
  Future<RespuestaSugerencia> sugerir({
    required String texto,
    ContextoSugerencia contexto = ContextoSugerencia.gasto,
  }) async {
    sugerenciasSolicitadas.add(texto);
    return RespuestaSugerencia(
      texto: texto,
      sugerencias: const <SugerenciaCategoria>[],
      ambigua: false,
    );
  }
}

PlanMensual planConGrupos({String mes = '2026-11'}) {
  return planDePrueba(
    mes: mes,
    ingresoReferencia: d('1000000'),
    grupos: const <GrupoCalculo>[
      GrupoCalculo(id: 1, nombre: 'Fijos', orden: 1),
      GrupoCalculo(id: 2, nombre: 'Variable', orden: 2),
    ],
    partidas: <PartidaSpec>[
      PartidaSpec(
        id: 1,
        nombre: 'Arriendo',
        categoriaId: 4,
        codigo: 'VIVIENDA_SUMINISTROS',
        tipo: TipoPresupuesto.necesidad,
        monto: d('400000'),
        grupoId: 1,
      ),
      PartidaSpec(
        id: 2,
        nombre: 'Netflix',
        categoriaId: 8,
        codigo: 'SUSCRIPCIONES_DIGITAL',
        tipo: TipoPresupuesto.deseo,
        monto: d('10000'),
        grupoId: 1,
      ),
      PartidaSpec(
        id: 3,
        nombre: 'Supermercado',
        categoriaId: 2,
        codigo: 'ALIMENTACION_BASE',
        tipo: TipoPresupuesto.necesidad,
        monto: d('250000'),
        grupoId: 2,
      ),
      PartidaSpec(
        id: 4,
        nombre: 'Transporte',
        categoriaId: 3,
        codigo: 'TRANSPORTE_MOVILIDAD',
        tipo: TipoPresupuesto.necesidad,
        monto: d('80000'),
        grupoId: 2,
      ),
    ],
  );
}

PlanMensual conReferencia(PlanMensual base) {
  return PlanMensual(
    mes: base.mes,
    existe: base.existe,
    ingresoReferencia: base.ingresoReferencia,
    calculo: PlanCalculado(
      resumen: base.calculo.resumen,
      partidas: base.calculo.partidas,
      porCategoria: <CategoriaResultado>[
        CategoriaResultado(
          categoriaId: 4,
          codigo: 'VIVIENDA_SUMINISTROS',
          tipo: TipoPresupuesto.necesidad,
          planificado: Decimal.zero,
          real: Decimal.zero,
          diferencia: Decimal.zero,
          porcentajeUsado: null,
          estado: EstadoEjecucion.bajoElPlan,
          referencia: ReferenciaCategoria(
            mesAnterior: Decimal.zero,
            promedio3Meses: Decimal.zero,
          ),
        ),
      ],
      repartoPorTipo: base.calculo.repartoPorTipo,
      guia: base.calculo.guia,
      grupos: base.calculo.grupos,
    ),
    partidas: base.partidas,
    grupos: base.grupos,
    avisos: base.avisos,
  );
}

Future<void> montar(
  WidgetTester tester,
  FakePlanMensualRepository repo, {
  GoRouter? router,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        planMensualRepositoryProvider.overrideWithValue(repo),
        categoriasRepositoryProvider.overrideWithValue(
          FakeCategoriasRepository(),
        ),
      ],
      child: router == null
          ? MaterialApp(theme: SaveUpTheme.light(), home: const PlanScreen())
          : MaterialApp.router(
              theme: SaveUpTheme.light(),
              routerConfig: router,
            ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra resumen, grupos y sliders de las partidas', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);

    expect(find.text('Resumen'), findsOneWidget);
    expect(find.textContaining(r'$740.000'), findsWidgets);
    expect(find.textContaining(r'$260.000'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Fijos'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Fijos'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Variable'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Variable'), findsOneWidget);
    expect(find.byType(Slider), findsWidgets);
    expect(find.text('Sin grupo'), findsNothing);
  });

  testWidgets(
    'el resumen explica las métricas y la guía abre el mes del plan',
    (WidgetTester tester) async {
      final PlanMensual plan = planDePrueba(
        mes: '2025-08',
        ingresoReferencia: d('1000000'),
        guia: GuiaCalculo(
          necesidades: d('50'),
          deseos: d('30'),
          ahorro: d('20'),
        ),
      );
      final FakePlanMensualRepository repo = FakePlanMensualRepository(
        plan: plan,
      );
      final GoRouter router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const PlanScreen()),
          GoRoute(
            path: AppRoutes.presupuestoGuia,
            builder: (_, state) =>
                GuiaPresupuestoScreen(planActual: state.extra as PlanMensual?),
          ),
        ],
      );
      addTearDown(router.dispose);
      await montar(tester, repo, router: router);

      expect(find.text('Planificación'), findsOneWidget);
      expect(find.text('Planificado'), findsOneWidget);
      expect(find.text('Libre'), findsOneWidget);
      expect(find.text('Margen'), findsOneWidget);
      expect(find.text('Lo que aún no ocupas'), findsOneWidget);
      expect(
        find.text('Porcentaje libre del ingreso de referencia'),
        findsOneWidget,
      );
      expect(
        find.text('Aún no hay montos planificados para distribuir.'),
        findsNothing,
      );
      final distribucion = find.text('Distribución por categoría');
      await tester.tap(distribucion);
      await tester.pumpAndSettle();
      expect(
        find.text('Aún no hay montos planificados para distribuir.'),
        findsOneWidget,
      );
      await tester.tap(distribucion);
      await tester.pumpAndSettle();
      expect(find.text('Ver detalle de la guía'), findsNothing);

      final Finder guia = find.text('Guía del presupuesto');
      await tester.scrollUntilVisible(guia, 150);
      await tester.tap(guia);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Necesidades 50 % · Deseos 30 %'),
        findsOneWidget,
      );

      final Finder detalle = find.text('Ver detalle de la guía');
      await tester.ensureVisible(detalle);
      await tester.tap(detalle);
      await tester.pumpAndSettle();
      expect(find.text('Mes 2025-08'), findsOneWidget);
      expect(find.text('Guía 50 %'), findsOneWidget);
      expect(repo.consultas, hasLength(1));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Planificación'), findsOneWidget);
      await tester.ensureVisible(guia);
      await tester.tap(guia);
      await tester.pumpAndSettle();
      expect(detalle, findsNothing);
    },
  );

  testWidgets('Crear planificación abre el formulario de la primera partida', (
    tester,
  ) async {
    await montar(
      tester,
      FakePlanMensualRepository(plan: planDePrueba(existe: false)),
    );
    expect(
      find.text('Aún no tienes una planificación para este mes.'),
      findsOneWidget,
    );
    expect(find.text('Sin definir'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));
    await tester.tap(find.text('Crear planificación'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva partida'), findsOneWidget);
  });

  testWidgets('Libre muestra el exceso y Margen requiere un ingreso positivo', (
    tester,
  ) async {
    final repo = FakePlanMensualRepository(
      plan: planDePrueba(
        ingresoReferencia: Decimal.zero,
        partidas: [
          PartidaSpec(
            id: 1,
            nombre: 'Arriendo',
            categoriaId: 4,
            codigo: 'VIVIENDA_SUMINISTROS',
            tipo: TipoPresupuesto.necesidad,
            monto: d('100000'),
          ),
        ],
      ),
    );
    await montar(tester, repo);
    expect(find.text('Excede el ingreso'), findsOneWidget);
    expect(find.text(r'-$100.000'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('el selector conserva la partida y recupera el ingreso manual', (
    tester,
  ) async {
    final repo = FakePlanMensualRepository(
      plan: planDePrueba(
        ingresoReferencia: d('600000'),
        partidas: [
          PartidaSpec(
            id: 1,
            nombre: 'Supermercado',
            categoriaId: 2,
            codigo: 'ALIMENTACION_BASE',
            tipo: TipoPresupuesto.necesidad,
            monto: d('100000'),
          ),
        ],
        movimientos: [
          MovimientoCalculo(
            monto: d('-30000'),
            tipo: TipoMovimientoPlan.gastoGeneral,
            partidaId: 1,
          ),
        ],
      ),
    )..saldo = d('470000');
    await montar(tester, repo);
    final selector = find.widgetWithText(SwitchListTile, 'Usar saldo actual');
    expect(tester.widget<SwitchListTile>(selector).value, isFalse);
    expect(find.text(r'$500.000'), findsOneWidget);

    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(selector).value, isTrue);
    expect(find.text(r'$400.000'), findsOneWidget);
    expect(repo.plan.partidas.single.real, d('30000'));
    expect(repo.plan.partidas.single.montoPlanificado, d('100000'));

    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(selector).value, isFalse);
    expect(find.text(r'$600.000'), findsOneWidget);
    expect(find.text(r'$500.000'), findsOneWidget);
    expect(
      repo.modos.map((solicitud) => solicitud.$2),
      ModoPlan.values.reversed,
    );
  });

  testWidgets('la torta agrega categorías y actualiza el detalle con el plan', (
    tester,
  ) async {
    final plan = planDePrueba(
      ingresoReferencia: d('1000000'),
      partidas: [
        for (final (id, categoria, codigo, monto) in [
          (1, 4, 'VIVIENDA_SUMINISTROS', '400000'),
          (2, 4, 'VIVIENDA_SUMINISTROS', '599999'),
          (3, 8, 'SUSCRIPCIONES_DIGITAL', '1'),
        ])
          PartidaSpec(
            id: id,
            nombre: 'Partida $id',
            categoriaId: categoria,
            codigo: codigo,
            tipo: TipoPresupuesto.necesidad,
            monto: d(monto),
          ),
      ],
      movimientos: [
        MovimientoCalculo(
          monto: d('-5000'),
          tipo: TipoMovimientoPlan.gastoGeneral,
          categoria: const CategoriaRef(
            id: 2,
            codigo: 'ALIMENTACION_BASE',
            tipo: TipoPresupuesto.necesidad,
          ),
        ),
      ],
    );
    final repo = FakePlanMensualRepository(plan: plan);
    await montar(tester, repo);
    await tester.tap(find.text('Distribución por categoría'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(PieChart), 155);
    final chart = tester.widget<PieChart>(find.byType(PieChart));
    expect(chart.data.sections.map((seccion) => seccion.value), [999999, 1]);

    final Finder categoria = find.textContaining('Vivienda ·');
    await tester.scrollUntilVisible(categoria, 155);
    await tester.ensureVisible(categoria);
    await tester.pumpAndSettle();
    expect(find.textContaining('< 0,1 %'), findsOneWidget);
    expect(find.textContaining('ALIMENTACION_BASE'), findsNothing);
    await tester.tap(categoria);
    await tester.pumpAndSettle();
    expect(find.textContaining(r'Planificado $999.999'), findsOneWidget);
    expect(find.textContaining(r'Gasto registrado $0'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PlanScreen)),
    );
    container.read(planMensualProvider.notifier).moverPartida(1, d('200000'));
    await tester.pumpAndSettle();
    expect(find.textContaining(r'Planificado $799.999'), findsOneWidget);
    expect(repo.lotes, isEmpty);
  });

  testWidgets(
    'la torta y la leyenda comparten colores distintos por categoría',
    (tester) async {
      const ids = [2, 8, 4, 5, 6, 7, 10, 11, 12, 13];
      final montos = ValueNotifier(false);
      addTearDown(montos.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriasProvider.overrideWith(
              (_) async => const [
                Categoria(
                  id: 2,
                  codigo: 'CAT_2',
                  nombre: 'Alimentación',
                  colorHex: '#FFC107',
                ),
                Categoria(
                  id: 8,
                  codigo: 'CAT_8',
                  nombre: 'Deudas',
                  colorHex: '#795548',
                ),
                Categoria(
                  id: 4,
                  codigo: 'CAT_4',
                  nombre: 'Vivienda',
                  colorHex: '#FFC107',
                ),
              ],
            ),
          ],
          child: MaterialApp(
            theme: SaveUpTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ValueListenableBuilder<bool>(
                  valueListenable: montos,
                  builder: (_, invertidos, _) => DistribucionPlanificadaCard(
                    plan: planDePrueba(
                      partidas: [
                        for (int i = 0; i < ids.length; i++)
                          PartidaSpec(
                            id: i + 1,
                            nombre: 'Partida ${ids[i]}',
                            categoriaId: ids[i],
                            codigo: 'CAT_${ids[i]}',
                            tipo: TipoPresupuesto.necesidad,
                            monto: Decimal.fromInt(
                              invertidos ? 100 + i : 100 - i,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final titulo = find.text('Distribución por categoría');
      await tester.tap(titulo);
      await tester.pumpAndSettle();
      List<Color> colores() => tester
          .widget<PieChart>(find.byType(PieChart))
          .data
          .sections
          .map((seccion) => seccion.color)
          .toList();
      final originales = colores();
      expect(originales.toSet(), hasLength(ids.length));
      expect(originales.take(2), const [Color(0xFFFFC107), Color(0xFF795548)]);
      expect(
        tester
            .widgetList<CircleAvatar>(find.byType(CircleAvatar))
            .map((avatar) => avatar.backgroundColor),
        originales,
      );

      montos.value = true;
      await tester.pumpAndSettle();
      expect(colores(), originales.reversed);

      await tester.tap(titulo);
      await tester.pumpAndSettle();
      expect(find.byType(PieChart), findsNothing);
      expect(find.text(r'Total planificado $1.045'), findsOneWidget);
      await tester.tap(titulo);
      await tester.pumpAndSettle();
      expect(colores(), originales.reversed);
    },
  );

  testWidgets('la distribución recuerda si está abierta o cerrada al volver', (
    tester,
  ) async {
    final repo = FakePlanMensualRepository(plan: planConGrupos());
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const PlanScreen()),
        GoRoute(path: '/otra', builder: (_, _) => const Scaffold()),
      ],
    );
    addTearDown(router.dispose);
    await montar(tester, repo, router: router);
    final titulo = find.text('Distribución por categoría');

    expect(find.text(r'Total planificado $740.000'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);

    for (final abierta in [true, false]) {
      await tester.tap(titulo);
      await tester.pumpAndSettle();
      router.go('/otra');
      await tester.pumpAndSettle();
      router.go('/');
      await tester.pumpAndSettle();
      expect(find.byType(PieChart), abierta ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('los grupos se pueden plegar y desplegar', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);

    await tester.scrollUntilVisible(
      find.text('Fijos'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Arriendo'), findsOneWidget);

    final contraer = find.byTooltip('Contraer grupo').first;
    await Scrollable.ensureVisible(tester.element(contraer), alignment: 0.45);
    await tester.pumpAndSettle();
    await tester.tap(contraer);
    await tester.pumpAndSettle();

    expect(find.text('Fijos'), findsOneWidget);
    expect(find.text('Arriendo'), findsNothing);
    expect(find.text('Netflix'), findsNothing);

    await tester.tap(find.byTooltip('Expandir grupo').first);
    await tester.pumpAndSettle();

    expect(find.text('Arriendo'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
  });

  testWidgets('el botón + abre el menú y lanza los diálogos', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);

    await tester.tap(find.byTooltip('Agregar a la planificación'));
    await tester.pumpAndSettle();
    expect(find.text('Crear grupo'), findsOneWidget);
    expect(find.text('Crear partida'), findsOneWidget);

    await tester.tapAt(const Offset(16, 120));
    await tester.pumpAndSettle();
    expect(find.text('Crear partida'), findsNothing);
    expect(find.text('Nueva partida'), findsNothing);

    await tester.tap(find.byTooltip('Agregar a la planificación'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Crear grupo'), findsNothing);

    await tester.tap(find.byTooltip('Agregar a la planificación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear partida'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva partida'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Agregar a la planificación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear grupo'));
    await tester.pumpAndSettle();
    expect(find.text('Grupos de planificación'), findsOneWidget);
  });

  testWidgets('recuerda el plegado al regresar al mismo mes', (tester) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (_, _) => const PlanScreen()),
        GoRoute(path: '/otra', builder: (_, _) => const Scaffold()),
      ],
    );
    addTearDown(router.dispose);
    await montar(tester, repo, router: router);
    final String mes = repo.consultas.single;

    Future<void> mostrarGrupos() async {
      await tester.scrollUntilVisible(
        find.text('Fijos'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    await mostrarGrupos();
    await tester.tap(find.byTooltip('Contraer grupo').first);
    await tester.pumpAndSettle();
    router.go('/otra');
    await tester.pumpAndSettle();
    router.go('/');
    await tester.pumpAndSettle();
    await mostrarGrupos();
    expect(find.text('Arriendo'), findsNothing);
    expect(find.byTooltip('Expandir grupo'), findsOneWidget);
    expect(find.byTooltip('Contraer grupo'), findsWidgets);

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pumpAndSettle();
    final String siguiente = repo.consultas.last;
    expect(siguiente, isNot(mes));
    // El repositorio falso devuelve un plan fijo. Simula aquí el mes pedido.
    repo.plan = planConGrupos(mes: siguiente);
    await tester.tap(find.byTooltip('Referencias históricas'));
    await tester.pumpAndSettle();
    await mostrarGrupos();
    expect(find.text('Arriendo'), findsOneWidget);
    expect(find.byTooltip('Expandir grupo'), findsNothing);
  });

  testWidgets('navegar al mes siguiente vuelve a consultar el plan', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);
    expect(repo.consultas, hasLength(1));

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pumpAndSettle();

    expect(repo.consultas, hasLength(2));
    expect(repo.consultas[0], isNot(repo.consultas[1]));
    expect(repo.consultas[1], matches(RegExp(r'^\d{4}-\d{2}$')));
  });

  testWidgets('Sin grupo también conserva el plegado al regresar', (
    tester,
  ) async {
    final repo = FakePlanMensualRepository(
      plan: planDePrueba(
        partidas: <PartidaSpec>[
          PartidaSpec(
            id: 1,
            nombre: 'Arriendo',
            categoriaId: 4,
            codigo: 'VIVIENDA_SUMINISTROS',
            tipo: TipoPresupuesto.necesidad,
            monto: d('400000'),
          ),
        ],
      ),
    );
    final router = GoRouter(
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (_, _) => const PlanScreen()),
        GoRoute(path: '/otra', builder: (_, _) => const Scaffold()),
      ],
    );
    addTearDown(router.dispose);
    await montar(tester, repo, router: router);

    Future<void> mostrarGrupo() => tester.scrollUntilVisible(
      find.text('Sin grupo'),
      250,
      scrollable: find.byType(Scrollable).first,
    );

    await mostrarGrupo();
    final contraer = find.byTooltip('Contraer grupo');
    await Scrollable.ensureVisible(tester.element(contraer), alignment: 0.45);
    await tester.pumpAndSettle();
    await tester.tap(contraer);
    await tester.pumpAndSettle();
    router.go('/otra');
    await tester.pumpAndSettle();
    router.go('/');
    await tester.pumpAndSettle();
    await mostrarGrupo();
    expect(find.byTooltip('Expandir grupo'), findsOneWidget);
    expect(find.text('Arriendo'), findsNothing);
  });

  testWidgets('el interruptor de referencias recarga y muestra los valores', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: conReferencia(planConGrupos()),
    );
    await montar(tester, repo);
    expect(repo.consultasReferencias.last, isFalse);

    await tester.tap(find.byTooltip('Referencias históricas'));
    await tester.pumpAndSettle();

    expect(repo.consultasReferencias.last, isTrue);
    await tester.scrollUntilVisible(
      find.text('Referencias históricas'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Mes anterior'), findsWidgets);
  });

  testWidgets('copiar un mes muestra los avisos como información', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    repo.avisosCopia = const <AvisoPlan>[
      AvisoPlan(
        motivo: 'SIN_COUOTA_EN_EL_MES',
        partidaId: 20,
        nombre: 'Cuota crédito',
        deudaId: 77,
        mensaje: 'La deuda no tiene cuota en este mes.',
      ),
    ];
    await montar(tester, repo);

    await tester.tap(find.byTooltip('Copiar desde otro mes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SimpleDialogOption).first);
    await tester.pumpAndSettle();

    expect(repo.copias, hasLength(1));
    expect(find.text('Avisos de la copia'), findsOneWidget);
    expect(
      find.textContaining('La deuda no tiene cuota en este mes.'),
      findsOneWidget,
    );
  });

  testWidgets('crear un grupo desde el diálogo', (WidgetTester tester) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);

    await tester.tap(find.byTooltip('Grupos'));
    await tester.pumpAndSettle();
    expect(find.text('Grupos de planificación'), findsOneWidget);
    expect(find.text('Todavía no hay grupos.'), findsOneWidget);

    await tester.tap(find.text('Nuevo grupo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Fijos');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(repo.grupos.single.nombre, 'Fijos');
    expect(find.text('Fijos'), findsWidgets);
  });

  testWidgets('editar el ingreso de referencia desde el resumen', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);
    expect(find.text(r'$1.000.000'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar ingreso de referencia'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ingreso mensual'),
      '900000',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(repo.ingresos.single.$2, d('900000'));
    expect(find.text(r'$900.000'), findsOneWidget);
    expect(find.text(r'$160.000'), findsOneWidget);
  });

  testWidgets('el ingreso de referencia valida el límite JSON', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);

    await tester.tap(find.byTooltip('Editar ingreso de referencia'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ingreso mensual'),
      '10000000000000',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(repo.ingresos, isEmpty);
    expect(
      find.text('El monto excede el máximo (13 enteros + 2 decimales).'),
      findsOneWidget,
    );
  });

  testWidgets('el alta de partida valida el límite JSON antes de crear', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    final FakeCategoriasRepository categorias = FakeCategoriasRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          planMensualRepositoryProvider.overrideWithValue(repo),
          categoriasRepositoryProvider.overrideWithValue(categorias),
        ],
        child: MaterialApp(
          theme: SaveUpTheme.light(),
          home: const PlanScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Agregar a la planificación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear partida'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre'),
      'Nueva partida',
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vivienda').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monto planificado'),
      '10000000000000',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(repo.partidasCreadas, isEmpty);
    expect(categorias.sugerenciasSolicitadas, contains('Nueva partida'));
    expect(
      find.text('El monto excede el máximo (13 enteros + 2 decimales).'),
      findsOneWidget,
    );
  });

  testWidgets('eliminar una partida pide confirmación y llama al DELETE', (
    WidgetTester tester,
  ) async {
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: planConGrupos(),
    );
    await montar(tester, repo);

    await tester.scrollUntilVisible(
      find.text('Arriendo'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Acciones de Arriendo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar partida?'), findsOneWidget);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(repo.partidasEliminadas, hasLength(1));
  });

  testWidgets('editar una partida vinculada bloquea categoría y monto', (
    WidgetTester tester,
  ) async {
    final PlanMensual plan = planDePrueba(
      ingresoReferencia: d('1000000'),
      partidas: <PartidaSpec>[
        PartidaSpec(
          id: 20,
          nombre: 'Cuota crédito',
          categoriaId: 8,
          codigo: 'DEUDAS',
          tipo: TipoPresupuesto.necesidad,
          monto: d('43500'),
          deudaId: 77,
          deudaNombre: 'Crédito auto',
        ),
      ],
    );
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: plan,
    );
    await montar(tester, repo);

    await tester.scrollUntilVisible(
      find.byTooltip('Acciones de Cuota crédito'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Enlazada a Crédito auto'), findsOneWidget);
    await tester.tap(find.byTooltip('Acciones de Cuota crédito'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('fijada por la deuda'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Monto planificado'),
      findsNothing,
    );
  });

  testWidgets('pagar una cuota abre su deuda y actualiza el estado al volver', (
    tester,
  ) async {
    PlanMensual conCuota(String pagado, {bool desactualizado = false}) =>
        planDePrueba(
          ingresoReferencia: d('100000'),
          partidas: <PartidaSpec>[
            PartidaSpec(
              id: 20,
              nombre: 'Cuota crédito',
              categoriaId: 8,
              codigo: 'DEUDAS',
              tipo: TipoPresupuesto.necesidad,
              monto: d('43500'),
              deudaId: 77,
              deudaNombre: 'Crédito auto',
              vinculoDesactualizado: desactualizado,
            ),
          ],
          movimientos: <MovimientoCalculo>[
            if (pagado != '0')
              MovimientoCalculo(
                monto: -d(pagado),
                tipo: TipoMovimientoPlan.pagoDeuda,
                deudaId: 77,
              ),
          ],
        );
    final repo = FakePlanMensualRepository(plan: conCuota('0'));
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (_, _) => const PlanScreen()),
        GoRoute(
          path: '/deudas/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Deuda ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await montar(tester, repo, router: router);

    Future<void> mostrarCuota() async {
      await tester.scrollUntilVisible(
        find.text('Cuota crédito'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    for (final (estado, pago) in <(String, String)>[
      ('Cuota pendiente', '10000'),
      ('Cuota parcial', '43500'),
    ]) {
      await mostrarCuota();
      expect(find.text(estado), findsOneWidget);
      await tester.ensureVisible(find.text('Pagar'));
      await tester.tap(find.text('Pagar'));
      await tester.pumpAndSettle();
      expect(find.text('Deuda 77'), findsOneWidget);
      repo.plan = conCuota(pago);
      router.pop();
      await tester.pumpAndSettle();
    }
    await mostrarCuota();
    expect(find.text('Cuota pagada'), findsOneWidget);
    expect(find.text('Cerca del plan'), findsNothing);
    expect(find.text('Pagar'), findsNothing);

    repo.plan = conCuota('0', desactualizado: true);
    await tester.tap(find.byTooltip('Referencias históricas'));
    await tester.pumpAndSettle();
    await mostrarCuota();
    expect(find.textContaining('se muestra el último monto'), findsOneWidget);
    expect(find.text('Pagar'), findsNothing);
  });
}
