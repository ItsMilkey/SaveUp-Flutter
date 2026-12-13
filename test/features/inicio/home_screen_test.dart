import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/network/token_store.dart';
import 'package:saveup_app/core/time/calendar_date.dart';
import 'package:saveup_app/features/inicio/presentation/widgets/movimientos_recientes.dart';
import 'package:saveup_app/features/inicio/data/quick_access_preferences.dart';
import 'package:saveup_app/features/inicio/presentation/widgets/tarjetas_resumen.dart';
import 'package:saveup_app/features/metas/domain/meta_ahorro.dart';
import 'package:saveup_app/features/movimientos/presentation/widgets/movimiento_fila.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_app.dart';
import '../metas/metas_fixtures.dart';

Map<String, Object?> meBody() => <String, Object?>{
  'rut': '12345678-5',
  'nombre': 'Ana',
  'apellido': 'Primerahija',
  'email': 'ana@example.cl',
  'fechaRegistro': '2026-01-15T10:30:00.000Z',
};

Map<String, Object?> movimientoJson({
  required int id,
  required num monto,
  required String descripcion,
  String fecha = '2026-11-05T12:00:00.000Z',
  String tipo = 'GASTO_GENERAL',
  String categoria = 'Alimentación Básica',
}) => <String, Object?>{
  'id': id,
  'monto': monto,
  'descripcion': descripcion,
  'fecha': fecha,
  'tipoMovimiento': tipo,
  'categoria': <String, Object?>{
    'id': 1,
    'codigo': 'ALIMENTACION_BASE',
    'nombre': categoria,
  },
};

Map<String, Object?> metaJson({
  required int id,
  required String nombre,
  num? montoObjetivo,
  String? fechaLimite,
  num montoActual = 0,
}) => <String, Object?>{
  'id': id,
  'nombre': nombre,
  'montoObjetivo': montoObjetivo,
  'fechaLimite': fechaLimite,
  'montoActual': montoActual,
};

Map<String, Object?> actividadJson({
  required int id,
  String tipo = 'INVITACION',
  bool accionRequerida = false,
  bool leida = false,
  String creadoEn = '2026-12-01T12:00:00.000Z',
}) => <String, Object?>{
  'id': id,
  'tipo': tipo,
  'tipoRecurso': 'META',
  'recursoId': 1,
  'accionRequerida': accionRequerida,
  'leida': leida,
  'creadoEn': creadoEn,
};

void main() {
  group('metaDestacada (D-C)', () {
    final CalendarDate hoy = CalendarDate(2026, 12, 3);

    test('elige la fecha límite futura más próxima', () {
      final List<MetaAhorro> metas = <MetaAhorro>[
        metaDePrueba(id: 1, nombre: 'Viaje', fechaLimite: '2027-06-30'),
        metaDePrueba(id: 2, nombre: 'Auto', fechaLimite: '2027-01-15'),
        metaDePrueba(id: 3, nombre: 'Casa', fechaLimite: '2027-03-01'),
      ];

      expect(metaDestacada(metas, hoy)?.nombre, 'Auto');
    });

    test('ignora las fechas límite ya vencidas', () {
      final List<MetaAhorro> metas = <MetaAhorro>[
        metaDePrueba(id: 1, nombre: 'Viaje', fechaLimite: '2027-06-30'),
        metaDePrueba(id: 2, nombre: 'Vencida', fechaLimite: '2026-01-15'),
        metaDePrueba(id: 3, nombre: 'Casa', fechaLimite: '2027-02-01'),
      ];

      expect(metaDestacada(metas, hoy)?.nombre, 'Casa');
    });

    test('sin fecha futura, toma la primera con objetivo', () {
      final List<MetaAhorro> metas = <MetaAhorro>[
        metaDePrueba(id: 1, nombre: 'Sin fecha', fechaLimite: null),
        metaDePrueba(id: 2, nombre: 'Pasada', fechaLimite: '2026-01-15'),
      ];

      expect(metaDestacada(metas, hoy)?.nombre, 'Sin fecha');
    });

    test('sin metas con objetivo devuelve null', () {
      final List<MetaAhorro> metas = <MetaAhorro>[
        metaDePrueba(id: 1, nombre: 'Libre', objetivo: null, fechaLimite: null),
      ];

      expect(metaDestacada(metas, hoy), isNull);
    });

    test('lista vacía devuelve null', () {
      expect(metaDestacada(const <MetaAhorro>[], hoy), isNull);
    });
  });

  late FakeHttpAdapter adapter;
  late InMemoryTokenStore tokenStore;
  late InMemoryQuickAccessPreferences quickAccessPreferences;

  setUp(() {
    adapter = FakeHttpAdapter();
    quickAccessPreferences = InMemoryQuickAccessPreferences();
    tokenStore = InMemoryTokenStore();
    tokenStore.save(token: 'jwt.vigente', refreshToken: 'refresh.vigente');
  });

  /// Handler base del Inicio; cada test decide metas y plan.
  HandleRequest inicio({
    ResponseBody Function()? metas,
    ResponseBody Function()? plan,
    List<Map<String, Object?>> movimientos = const <Map<String, Object?>>[],
    List<Map<String, Object?>> actividad = const <Map<String, Object?>>[],
  }) {
    return (RequestOptions options) async {
      if (options.path.endsWith('/app/version')) {
        return versionResponse();
      }
      if (options.path.endsWith('/usuarios/me')) {
        return jsonResponse(meBody());
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse(saldo: 1234567);
      }
      if (options.path.endsWith('/colaboraciones/actividad/me')) {
        return jsonResponse(actividad);
      }
      if (options.method == 'PATCH' &&
          options.path.contains('/colaboraciones/actividad/')) {
        return ResponseBody.fromString('', 204);
      }
      if (options.path.endsWith('/colaboraciones/metas/me') ||
          options.path.endsWith('/colaboraciones/deudas-directas/me') ||
          options.path.endsWith('/colaboraciones/deudas-grupales/me') ||
          options.path.endsWith('/colaboraciones/invitaciones/me')) {
        return jsonResponse(<Object?>[]);
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return jsonResponse(<String, Object?>{
          'content': movimientos,
          'currentPage': 0,
          'totalItems': movimientos.length,
          'totalPages': 1,
        });
      }
      if (options.path.endsWith('/metas/me')) {
        return metas?.call() ?? jsonResponse(<Object?>[]);
      }
      if (options.path.contains('/planes/')) {
        return plan?.call() ?? planResumenResponse();
      }
      fail('petición inesperada: ${options.path}');
    };
  }

  Future<void> abrirInicio(
    WidgetTester tester, {
    Size size = const Size(420, 1600),
  }) async {
    // Alto suficiente para que el sliver construya las tarjetas y la lista.
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      testApp(
        adapter: adapter,
        tokenStore: tokenStore,
        quickAccessPreferences: quickAccessPreferences,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Inicio descarta los datos de la cuenta anterior al iniciar sesión',
    (tester) async {
      bool otraCuenta = false;
      final handlerAnterior = inicio(
        plan: () => planResumenResponse(ingresoReal: 876543),
        movimientos: [
          movimientoJson(id: 1, monto: -100, descripcion: 'Compra de Ana'),
        ],
      );
      adapter.handler = (options) async {
        if (options.path.endsWith('/auth/logout')) {
          return ResponseBody.fromString('', 204);
        }
        if (options.path.endsWith('/usuarios/login')) {
          otraCuenta = true;
          return jsonResponse({
            'token': 'jwt.segunda',
            'refreshToken': 'refresh.segunda',
            'expiraEn': '2026-12-31T00:00:00.000Z',
          });
        }
        if (otraCuenta) {
          if (options.path.endsWith('/usuarios/me')) {
            return jsonResponse({
              ...meBody(),
              'rut': '11111111-1',
              'nombre': 'Beatriz',
              'email': 'beatriz@example.cl',
            });
          }
          if (options.path.endsWith('/saldos/me')) {
            return saldoResponse(saldo: 18000);
          }
          if (options.path.endsWith('/movimientos/paginados/me')) {
            return paginaVaciaResponse();
          }
          if (options.path.contains('/planes/')) {
            return planResumenResponse();
          }
        }
        return handlerAnterior(options);
      };
      await abrirInicio(tester);
      expect(find.text(r'$1.234.567'), findsOneWidget);
      expect(find.text('Compra de Ana'), findsOneWidget);

      await tester.tap(find.byTooltip('Menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Correo'),
        'beatriz@example.cl',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contraseña'),
        'contrasena1',
      );
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Beatriz', findRichText: true), findsWidgets);
      expect(find.text('Compra de Ana'), findsNothing);
      expect(find.text(r'$1.234.567'), findsNothing);
      expect(find.text(r'$876.543'), findsNothing);
      expect(find.text(r'$18.000'), findsOneWidget);
    },
  );

  testWidgets('muestra el libre y modo del mes y abre Planificación', (
    tester,
  ) async {
    adapter.handler = inicio(
      plan: () => planResumenResponse(
        existe: true,
        modo: 'SALDO_ACTUAL',
        saldoActual: 470000,
        libre: 400000,
      ),
    );
    await abrirInicio(tester);
    expect(find.text('Saldo actual'), findsOneWidget);
    expect(find.text(r'$400.000 libres'), findsOneWidget);
    final acceso = find.text('Ver planificación');
    await tester.ensureVisible(acceso);
    await tester.pumpAndSettle();
    await tester.tap(acceso);
    await tester.pumpAndSettle();
    expect(find.text('Usar saldo actual'), findsOneWidget);
  });

  testWidgets('muestra saludo, saldo, resumen y cinco recientes', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      metas: () => jsonResponse(<Object?>[
        metaJson(
          id: 1,
          nombre: 'Viaje vencido',
          montoObjetivo: 900000,
          fechaLimite: '2026-01-15',
          montoActual: 100000,
        ),
        metaJson(
          id: 2,
          nombre: 'Viaje a Japón',
          montoObjetivo: 1500000,
          fechaLimite: '2027-06-30',
          montoActual: 250000,
        ),
      ]),
      plan: () => planResumenResponse(ingresoReal: 700000),
      movimientos: <Map<String, Object?>>[
        for (int i = 1; i <= 7; i++)
          movimientoJson(id: i, monto: -1000, descripcion: 'Movimiento $i'),
      ],
    );

    await abrirInicio(tester);

    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(
        find.bySemanticsLabel(r'Entradas · $700.000').hitTestable(),
        findsOneWidget,
      );
    } finally {
      semantics.dispose();
    }

    // Saludo y saldo total.
    expect(find.text('¡Hola, Ana!'), findsOneWidget);
    expect(find.text('Saldo total'), findsOneWidget);
    expect(find.text(r'$1.234.567'), findsOneWidget);

    // Ingresos del mes desde `resumen.ingresoReal`.
    expect(find.text('Ingresos del mes'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TarjetasResumen),
        matching: find.text(r'$700.000'),
      ),
      findsOneWidget,
    );

    // Recientes: como máximo cinco, con su acción.
    expect(find.byType(MovimientoFila), findsNWidgets(5));
    expect(find.text('Movimiento 5'), findsOneWidget);
    expect(find.text('Movimiento 6'), findsNothing);
    expect(find.text('Ver todos'), findsOneWidget);
    expect(find.text('Nuevo'), findsOneWidget);
  });

  testWidgets('el saldo se reduce con el scroll y el resumen es más angosto', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      movimientos: <Map<String, Object?>>[
        for (int i = 1; i <= 5; i++)
          movimientoJson(id: i, monto: -1000, descripcion: 'Movimiento $i'),
      ],
    );

    await abrirInicio(tester, size: const Size(360, 640));

    final Finder amount = find.text(r'$1.234.567');
    double amountSize() => tester.widget<Text>(amount).style!.fontSize!;
    expect(amountSize(), 48);
    expect(find.text('SaveUp'), findsOneWidget);
    expect(
      tester.getCenter(find.byTooltip('Notificaciones')).dx,
      lessThan(tester.getCenter(find.text('SaveUp')).dx),
    );
    expect(tester.getCenter(amount).dx, 180);
    expect(
      tester.getSize(find.byType(TarjetasResumen)).width,
      lessThan(tester.getSize(find.byType(MovimientosRecientes)).width),
    );

    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(24);
    await tester.pump();
    expect(amountSize(), 40);

    position.jumpTo(48);
    await tester.pump();
    expect(amountSize(), 32);

    final Finder scrollView = find.byType(CustomScrollView);
    final Finder newButton = find.text('Nuevo');
    expect(tester.getBottomLeft(scrollView).dy, 640);
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(amount.hitTestable(), findsOneWidget);
    expect(amountSize(), 32);
    expect(find.text('SaveUp'), findsNothing);
    expect(find.byTooltip('Notificaciones').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Menú').hitTestable(), findsOneWidget);
    final Finder lastRow = find.ancestor(
      of: find.text('Movimiento 5'),
      matching: find.byType(MovimientoFila),
    );
    expect(
      tester.getBottomLeft(lastRow).dy,
      lessThan(tester.getTopLeft(newButton).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('una meta configurada conserva su estado vacío', (tester) async {
    await quickAccessPreferences.write(
      meBody()['rut']! as String,
      <QuickAccess>[quickAccess(QuickAccessType.goal)],
    );
    adapter.handler = inicio();

    await abrirInicio(tester);

    expect(find.text('Meta de ahorro'), findsOneWidget);
    expect(find.text('Sin meta todavía'), findsOneWidget);
  });

  testWidgets('el editor guarda una meta elegida y habilita el carrusel', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      metas: () => jsonResponse(<Object?>[
        metaJson(id: 4, nombre: 'Viaje elegido', montoActual: 2500),
      ]),
      plan: () =>
          planResumenResponse(ingresoReal: 700000, gastoRealTotal: 25000),
    );

    await abrirInicio(tester);
    expect(find.text('Ingresos del mes'), findsOneWidget);
    expect(find.text('Gastos del mes'), findsOneWidget);
    expect(find.byTooltip('Acceso 1 de 1'), findsNothing);

    await tester.tap(find.byTooltip('Editar accesos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir acceso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Viaje elegido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final Finder secondDot = find.byTooltip('Acceso 2 de 2');
    expect(find.byTooltip('Acceso 1 de 2'), findsOneWidget);
    expect(find.text('1 de 2'), findsNothing);
    await tester.tap(secondDot);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: secondDot, matching: find.byIcon(Icons.circle)),
      findsOneWidget,
    );
    expect(find.text('Viaje elegido').hitTestable(), findsOneWidget);
    final String account = meBody()['rut']! as String;
    expect((await quickAccessPreferences.read(account)).last.resourceId, 4);
    expect(
      await quickAccessPreferences.read('otra cuenta'),
      defaultQuickAccesses,
    );

    await tester.tap(find.byTooltip('Editar accesos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quitar acceso 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect((await quickAccessPreferences.read(account)), hasLength(2));
  });

  testWidgets('guardar un grupo muestra el real y planificado de su ID', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      plan: () => planResumenResponse(
        existe: true,
        grupos: <Map<String, Object?>>[
          <String, Object?>{
            'id': 3,
            'nombre': 'Gastos fijos de prueba',
            'orden': 1,
            'planificado': 12500,
            'real': 2500,
            'partidaIds': <int>[],
          },
        ],
      ),
    );
    await abrirInicio(tester);
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).hitTestable().last);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Editar accesos'));
    await tester.pumpAndSettle();
    await tap('Añadir acceso');
    await tap('Planificación');
    await tap('Grupo del plan');
    await tap('Gastos fijos de prueba');
    await tap('Guardar');
    await tester.tap(find.byTooltip('Acceso 2 de 2'));
    await tester.pumpAndSettle();

    expect(find.text('Gastos fijos de prueba').hitTestable(), findsOneWidget);
    expect(find.text(r'Usado · $2.500').hitTestable(), findsOneWidget);
    expect(find.text(r'Planificado · $12.500').hitTestable(), findsOneWidget);
    expect(
      (await quickAccessPreferences.read(meBody()['rut']! as String)).last,
      quickAccess(QuickAccessType.planGroup, resourceId: 3),
    );
  });

  testWidgets('una partida de otro mes no se sustituye aunque coincida el ID', (
    WidgetTester tester,
  ) async {
    await quickAccessPreferences.write(
      meBody()['rut']! as String,
      <QuickAccess>[
        quickAccess(QuickAccessType.planItem, resourceId: 9, month: '2020-01'),
      ],
    );
    adapter.handler = inicio(
      plan: () => planResumenResponse(
        existe: true,
        partidas: <Map<String, Object?>>[
          <String, Object?>{
            'id': 9,
            'nombre': 'Partida de otro mes',
            'categoriaId': 4,
            'categoriaCodigo': 'VIVIENDA_SUMINISTROS',
            'montoPlanificado': 12500,
            'real': 0,
            'diferencia': 12500,
            'estado': 'BAJO_EL_PLAN',
            'orden': 1,
            'actualizadoEn': '2026-12-08T00:00:00Z',
          },
        ],
      ),
    );

    await abrirInicio(tester);

    expect(
      find.text('No disponible este mes. Elige otro acceso.'),
      findsOneWidget,
    );
    expect(find.text('Partida de otro mes'), findsNothing);
  });

  testWidgets('«Ver todos» abre el listado completo de movimientos', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      movimientos: <Map<String, Object?>>[
        for (int i = 1; i <= 7; i++)
          movimientoJson(id: i, monto: -1000, descripcion: 'Movimiento $i'),
      ],
    );

    await abrirInicio(tester);
    await tester.ensureVisible(find.text('Ver todos'));
    await tester.tap(find.text('Ver todos'));
    await tester.pumpAndSettle();

    // El listado completo tiene su propio FAB y muestra los siete.
    expect(find.text('Nuevo'), findsOneWidget);
    expect(find.text('7 movimiento(s)'), findsOneWidget);
    expect(find.byType(MovimientoFila), findsNWidgets(7));
  });

  testWidgets('la campana cuenta acción requerida y no leídas', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      actividad: <Map<String, Object?>>[
        actividadJson(id: 1, accionRequerida: true, leida: true),
        actividadJson(id: 2),
        actividadJson(id: 3, leida: true),
      ],
    );

    await abrirInicio(tester);

    expect(find.byTooltip('Notificaciones, 2 sin leer'), findsOneWidget);
  });

  testWidgets('la campana trae invitaciones y movimientos nuevos al abrir', (
    WidgetTester tester,
  ) async {
    final List<Map<String, Object?>> actividad = <Map<String, Object?>>[
      <String, Object?>{
        ...actividadJson(id: 1, accionRequerida: true),
        'invitacion': <String, Object?>{
          'id': 7,
          'tipoRecurso': 'META',
          'recursoId': 1,
          'nombreRecurso': 'Viaje compartido',
          'nombreCreador': 'Bea Test',
          'emailInvitado': 'ana@example.com',
          'estado': 'PENDIENTE',
          'expiraEn': '2026-12-08T12:00:00.000Z',
        },
      },
    ];
    adapter.handler = inicio(actividad: actividad);

    await abrirInicio(tester);
    expect(find.byTooltip('Notificaciones, 1 sin leer'), findsOneWidget);

    actividad.add(<String, Object?>{
      ...actividadJson(id: 2, tipo: 'MOVIMIENTO_CONFIRMADO'),
      'operacion': <String, Object?>{
        'id': 8,
        'tipoRecurso': 'META',
        'recursoId': 1,
        'tipo': 'APORTE_META',
        'monto': 2500,
        'descripcion': 'Aporte al viaje',
        'registradoPor': 'Bea Test',
        'estado': 'CONFIRMADO',
        'creadoEn': '2026-12-01T12:05:00.000Z',
      },
    });
    await tester.tap(find.byTooltip('Notificaciones, 1 sin leer'));
    await tester.pumpAndSettle();

    expect(find.text('Notificaciones'), findsOneWidget);
    expect(find.text('Viaje compartido'), findsOneWidget);
    expect(find.text('Requiere respuesta'), findsOneWidget);
    expect(find.text('Aporte al viaje'), findsOneWidget);
    expect(find.textContaining(r'Bea Test · $2.500'), findsOneWidget);
    expect(find.text('Nueva'), findsOneWidget);
    expect(find.text('Ver todo'), findsOneWidget);

    await tester.tap(find.text('Ver todo'));
    await tester.pumpAndSettle();

    expect(find.text('Colaboraciones'), findsOneWidget);
  });

  testWidgets('abrir una novedad la marca leída y navega', (
    WidgetTester tester,
  ) async {
    adapter.handler = inicio(
      actividad: <Map<String, Object?>>[actividadJson(id: 5)],
    );

    await abrirInicio(tester);
    await tester.tap(find.byTooltip('Notificaciones, 1 sin leer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva invitación'));
    await tester.pumpAndSettle();

    expect(
      adapter.requests.where(
        (RequestOptions r) =>
            r.method == 'PATCH' &&
            r.path.endsWith('/colaboraciones/actividad/5/leida'),
      ),
      hasLength(1),
    );
    expect(find.text('Colaboraciones'), findsOneWidget);
  });
}

/// Firma del handler falso (alias local para no importar `dio` en dos sitios).
typedef HandleRequest = Future<ResponseBody> Function(RequestOptions options);
