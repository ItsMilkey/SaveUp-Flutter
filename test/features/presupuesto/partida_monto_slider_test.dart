import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/design_system/design_system.dart';
import 'package:saveup_app/features/presupuesto/data/dio_plan_mensual_repository.dart';
import 'package:saveup_app/features/presupuesto/domain/plan_calculo.dart';
import 'package:saveup_app/features/presupuesto/domain/plan_mensual.dart';
import 'package:saveup_app/features/presupuesto/presentation/controllers/plan_mensual_controller.dart';
import 'package:saveup_app/features/presupuesto/presentation/widgets/partida_monto_slider.dart';

import 'plan_fixtures.dart';

void main() {
  testWidgets('solo el ajuste horizontal cambia el monto y envía un PATCH', (
    WidgetTester tester,
  ) async {
    final PlanMensual plan = planDePrueba(
      ingresoReferencia: d('1000000'),
      partidas: <PartidaSpec>[
        PartidaSpec(
          id: 1,
          nombre: 'Arriendo',
          categoriaId: 4,
          codigo: 'VIVIENDA_SUMINISTROS',
          tipo: TipoPresupuesto.necesidad,
          monto: d('400000.25'),
        ),
      ],
    );
    final FakePlanMensualRepository repo = FakePlanMensualRepository(
      plan: plan,
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [planMensualRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await container.read(planMensualProvider.notifier).cargar('2026-11');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: SaveUpTheme.light(),
          home: Scaffold(
            body: ListView(
              children: <Widget>[
                const PartidaMontoSlider(partidaId: 1),
                Consumer(
                  builder: (BuildContext context, WidgetRef ref, _) {
                    final PlanMensualState estado = ref.watch(
                      planMensualProvider,
                    );
                    return Text(
                      'total ${estado.plan!.calculo.resumen.planificadoTotal}',
                      key: const ValueKey<String>('total'),
                    );
                  },
                ),
                const SizedBox(height: 900),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    String total() =>
        tester.widget<Text>(find.byKey(const ValueKey<String>('total'))).data!;
    final String totalInicial = total();
    expect(find.byType(Slider), findsOneWidget);

    final Finder slider = find.byType(Slider);
    final ScrollPosition scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    for (final Offset desplazamiento in <Offset>[
      const Offset(0, -45),
      const Offset(6, -45),
    ]) {
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      final TestGesture scrollGesture = await tester.startGesture(
        tester.getCenter(slider) + const Offset(120, 0),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(total(), totalInicial);
      await scrollGesture.moveBy(desplazamiento);
      await scrollGesture.moveBy(desplazamiento);
      await scrollGesture.up();
      await tester.pumpAndSettle();
      expect(scroll.pixels, greaterThan(0));
      expect(repo.lotes, isEmpty);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(total(), totalInicial);
    }

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(slider),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.moveBy(const Offset(-90, 0));
    await tester.pump();

    // Recalculó en el mismo frame y todavía no hay HTTP.
    expect(total(), isNot(totalInicial));
    expect(repo.lotes, isEmpty);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(repo.lotes, hasLength(1));
    expect(repo.lotes.single.single.partidaId, 1);
    expect(repo.lotes.single.single.monto, isNot(d('400000.25')));
  });

  testWidgets('partida vinculada a deuda no ofrece slider', (
    WidgetTester tester,
  ) async {
    final PlanMensual plan = planDePrueba(
      ingresoReferencia: d('1000000'),
      partidas: <PartidaSpec>[
        PartidaSpec(
          id: 20,
          nombre: 'Cuota crédito',
          categoriaId: 9,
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
    final ProviderContainer container = ProviderContainer(
      overrides: [planMensualRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await container.read(planMensualProvider.notifier).cargar('2026-11');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: SaveUpTheme.light(),
          home: const Scaffold(body: PartidaMontoSlider(partidaId: 20)),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Slider), findsNothing);
    expect(find.text('Enlazada a Crédito auto'), findsOneWidget);
    expect(find.text('Bajo el plan'), findsNothing);
    expect(find.textContaining('Cuota pendiente'), findsOneWidget);
  });

  testWidgets('el máximo del slider no supera el remanente documentado', (
    WidgetTester tester,
  ) async {
    final PlanMensual plan = planDePrueba(
      ingresoReferencia: d('400000'),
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
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [
        planMensualRepositoryProvider.overrideWithValue(
          FakePlanMensualRepository(plan: plan),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(planMensualProvider.notifier).cargar('2026-11');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: SaveUpTheme.light(),
          home: const Scaffold(body: PartidaMontoSlider(partidaId: 1)),
        ),
      ),
    );

    final Slider slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.max, 400000);
    expect(slider.value, 400000);
    // Sin remanente aún se puede bajar la asignación.
    expect(slider.onChanged, isNotNull);
  });

  testWidgets(
    'sin monto ni remanente no muestra un slider con rango ficticio',
    (WidgetTester tester) async {
      final PlanMensual plan = planDePrueba(
        ingresoReferencia: d('0'),
        partidas: <PartidaSpec>[
          PartidaSpec(
            id: 1,
            nombre: 'Arriendo',
            categoriaId: 4,
            codigo: 'VIVIENDA_SUMINISTROS',
            tipo: TipoPresupuesto.necesidad,
            monto: d('0'),
          ),
        ],
      );
      final ProviderContainer container = ProviderContainer(
        overrides: [
          planMensualRepositoryProvider.overrideWithValue(
            FakePlanMensualRepository(plan: plan),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(planMensualProvider.notifier).cargar('2026-11');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: SaveUpTheme.light(),
            home: const Scaffold(body: PartidaMontoSlider(partidaId: 1)),
          ),
        ),
      );

      expect(find.byType(Slider), findsNothing);
      expect(
        find.text('No hay remanente disponible para asignar.'),
        findsOneWidget,
      );
    },
  );
}
