import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/app/router.dart';
import 'package:saveup_app/app/routes.dart';
import 'package:saveup_app/core/design_system/design_system.dart';
import 'package:saveup_app/core/network/token_store.dart';
import 'package:saveup_app/features/movimientos/presentation/widgets/tarjeta_balance_mes.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_app.dart';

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

Map<String, Object?> categoriaJson(
  int id,
  String codigo,
  String nombre, {
  String? tipo,
}) => <String, Object?>{
  'id': id,
  'codigo': codigo,
  'nombre': nombre,
  'tipoPresupuesto': ?tipo,
};

ResponseBody categoriasResponse() => jsonResponse(<Object?>[
  categoriaJson(1, 'ALIMENTACION_BASE', 'Alimentación Básica', tipo: 'NECESIDAD'),
  categoriaJson(2, 'OCIO_RECREACION', 'Ocio y Recreación', tipo: 'DESEO'),
  categoriaJson(3, 'SUELDO', 'Sueldo', tipo: 'OTROS'),
]);

void main() {
  group('balanceDelMes (D18)', () {
    test('sin ingreso no hay barra', () {
      expect(
        balanceDelMes(gasto: Decimal.fromInt(1000), ingreso: Decimal.zero),
        isNull,
      );
    });

    test('cortes 80 % y 100 % por multiplicación cruzada', () {
      Decimal ingreso = Decimal.fromInt(100000);
      BalanceMes? calcular(int gasto) => balanceDelMes(
        gasto: Decimal.fromInt(gasto),
        ingreso: ingreso,
      );

      expect(calcular(50000)!.tone, NeoProgressTone.bajo);
      expect(calcular(79999)!.tone, NeoProgressTone.bajo);
      expect(calcular(80000)!.tone, NeoProgressTone.cerca);
      expect(calcular(100000)!.tone, NeoProgressTone.cerca);
      expect(calcular(100001)!.tone, NeoProgressTone.sobre);
      expect(calcular(150000)!.progreso, 1);
    });

    test('porcentaje redondeado sin decimales', () {
      final BalanceMes balance = balanceDelMes(
        gasto: Decimal.fromInt(12500),
        ingreso: Decimal.fromInt(100000),
      )!;
      expect(balance.porcentaje.toString(), '13');
    });
  });

  late FakeHttpAdapter adapter;
  late InMemoryTokenStore tokenStore;

  setUp(() {
    adapter = FakeHttpAdapter();
    tokenStore = InMemoryTokenStore();
    tokenStore.save(token: 'jwt.vigente', refreshToken: 'refresh.vigente');
  });

  /// Respuestas comunes del shell y del catálogo.
  ResponseBody? baseGet(RequestOptions options) {
    if (options.path.endsWith('/app/version')) {
      return versionResponse();
    }
    if (options.path.endsWith('/usuarios/me')) {
      return jsonResponse(meBody());
    }
    if (options.path.endsWith('/metas/me')) {
      return jsonResponse(<Object?>[]);
    }
    if (options.path.endsWith('/colaboraciones/actividad/me')) {
      return jsonResponse(<Object?>[]);
    }
    if (options.path.endsWith('/categorias')) {
      return categoriasResponse();
    }
    if (options.path.contains('/planes/')) {
      return planResumenResponse();
    }
    return null;
  }

  Future<void> abrirMovimientos(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(testApp(adapter: adapter, tokenStore: tokenStore));
    await tester.pumpAndSettle();
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container.read(routerProvider).go(AppRoutes.movimientos);
    await tester.pumpAndSettle();
  }

  testWidgets('muestra el balance del mes y los movimientos', (
    WidgetTester tester,
  ) async {
    adapter.handler = (RequestOptions options) async {
      if (options.path.contains('/planes/')) {
        return planResumenResponse(
          ingresoReal: 100000,
          gastoRealTotal: 12500,
          disponibleReal: 87500,
        );
      }
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse(saldo: -12500);
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            movimientoJson(
              id: 1,
              monto: -12500,
              descripcion: 'Supermercado',
            ),
            movimientoJson(
              id: 2,
              monto: 50000,
              descripcion: 'Sueldo',
              tipo: 'INGRESO_GENERAL',
              categoria: 'Sueldo',
            ),
          ],
          'currentPage': 0,
          'totalItems': 2,
          'totalPages': 1,
        });
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);

    // Balance del mes: gasto real sobre ingreso real (D18).
    expect(find.text('Balance del mes'), findsOneWidget);
    expect(find.text('GASTADO'), findsOneWidget);
    expect(find.text(r'$12.500'), findsOneWidget);
    expect(find.text('DISPONIBLE'), findsOneWidget);
    expect(find.text(r'$87.500'), findsOneWidget);
    expect(find.text(r'de $100.000'), findsOneWidget);
    expect(find.text('13 % gastado'), findsOneWidget);
    expect(find.byType(NeoProgress), findsOneWidget);

    // Lista de movimientos.
    expect(find.text('Supermercado'), findsOneWidget);
    expect(find.text('Sueldo'), findsOneWidget);
    expect(find.textContaining('· Sueldo'), findsOneWidget);
    expect(find.text(r'-$12.500'), findsOneWidget);
    expect(find.text(r'$50.000'), findsOneWidget);
    expect(find.textContaining('05-11-2026'), findsNWidgets(2));
    expect(find.text('2 movimiento(s)'), findsOneWidget);
  });

  testWidgets('el balance y los filtros aguantan text scale 2.0', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse();
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return paginaVaciaResponse();
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Balance del mes'), findsOneWidget);
    expect(find.text('Filtrar por'), findsOneWidget);
    expect(find.text('Categoría'), findsOneWidget);
    expect(find.text('Desde'), findsOneWidget);
    expect(find.text('Hasta'), findsOneWidget);
  });

  testWidgets('sin ingreso no dibuja la barra y ofrece ir al plan', (
    WidgetTester tester,
  ) async {
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse();
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return paginaVaciaResponse();
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);

    expect(find.text('Balance del mes'), findsOneWidget);
    expect(find.byType(NeoProgress), findsNothing);
    expect(
      find.textContaining('Sin ingresos este mes'),
      findsOneWidget,
    );
    expect(find.text('Ver plan'), findsOneWidget);
  });

  testWidgets('el error del balance no oculta la lista', (
    WidgetTester tester,
  ) async {
    adapter.handler = (RequestOptions options) async {
      if (options.path.contains('/planes/')) {
        return problemResponse('ERROR_INTERNO', statusCode: 500);
      }
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse();
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            movimientoJson(id: 1, monto: -12500, descripcion: 'Supermercado'),
          ],
          'currentPage': 0,
          'totalItems': 1,
          'totalPages': 1,
        });
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);

    expect(find.text('Balance del mes'), findsNothing);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Supermercado'), findsOneWidget);
  });

  testWidgets('scroll infinito pide la página siguiente y se detiene', (
    WidgetTester tester,
  ) async {
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse(saldo: 100000);
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        final int page = options.queryParameters['page'] as int;
        expect(options.queryParameters['size'], 50);
        if (page == 0) {
          return jsonResponse(<String, Object?>{
            'content': <Object?>[
              for (int i = 1; i <= 10; i++)
                movimientoJson(
                  id: i,
                  monto: -1000,
                  descripcion: 'Movimiento $i',
                ),
            ],
            'currentPage': 0,
            'totalItems': 11,
            'totalPages': 2,
          });
        }
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            movimientoJson(id: 11, monto: -3000, descripcion: 'Once'),
          ],
          'currentPage': 1,
          'totalItems': 11,
          'totalPages': 2,
        });
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);
    expect(find.text('Movimiento 1'), findsOneWidget);
    expect(find.text('Once'), findsNothing);

    // Llegar cerca del final dispara la siguiente página.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
    await tester.pumpAndSettle();

    expect(find.text('Once'), findsOneWidget);
    expect(find.text('No hay más movimientos.'), findsOneWidget);
    expect(
      adapter.requests.where(
        (RequestOptions r) =>
            r.path.endsWith('/movimientos/paginados/me') &&
            r.queryParameters['page'] == 1,
      ),
      hasLength(1),
    );
  });

  testWidgets('filtrar por tipo reinicia el listado desde page=0', (
    WidgetTester tester,
  ) async {
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse();
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        final bool filtrado =
            options.queryParameters['tipoMovimiento'] == 'GASTO_GENERAL';
        if (filtrado) {
          return paginaVaciaResponse();
        }
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            movimientoJson(id: 1, monto: 50000, descripcion: 'Sueldo'),
          ],
          'currentPage': 0,
          'totalItems': 1,
          'totalPages': 1,
        });
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);
    expect(find.text('Cargando movimientos…'), findsNothing);

    await tester.tap(find.text('Todos los tipos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gasto').last);
    await tester.pumpAndSettle();

    // Petición con el filtro y reinicio en page 0.
    final RequestOptions ultima = adapter.requests.lastWhere(
      (RequestOptions r) => r.path.endsWith('/movimientos/paginados/me'),
    );
    expect(ultima.queryParameters['tipoMovimiento'], 'GASTO_GENERAL');
    expect(ultima.queryParameters['page'], 0);
    expect(find.text('No hay movimientos para estos filtros.'), findsOneWidget);
    expect(find.text('Quitar filtros'), findsOneWidget);

    // Quitar filtros vuelve a pedir sin tipoMovimiento.
    await tester.tap(find.text('Quitar filtros'));
    await tester.pumpAndSettle();
    final RequestOptions sinFiltro = adapter.requests.lastWhere(
      (RequestOptions r) => r.path.endsWith('/movimientos/paginados/me'),
    );
    expect(sinFiltro.queryParameters.containsKey('tipoMovimiento'), isFalse);
    expect(find.text('Sueldo'), findsOneWidget);
  });

  testWidgets('filtrar por categoría envía categoriaId y se puede quitar', (
    WidgetTester tester,
  ) async {
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        return saldoResponse();
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        if (options.queryParameters['categoriaId'] == 2) {
          return paginaVaciaResponse();
        }
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            movimientoJson(id: 1, monto: -1000, descripcion: 'Cine'),
          ],
          'currentPage': 0,
          'totalItems': 1,
          'totalPages': 1,
        });
      }
      fail('petición inesperada: ${options.path}');
    };

    await abrirMovimientos(tester);

    await tester.tap(find.text('Categoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocio y Recreación'));
    await tester.pumpAndSettle();

    final RequestOptions filtrada = adapter.requests.lastWhere(
      (RequestOptions r) => r.path.endsWith('/movimientos/paginados/me'),
    );
    expect(filtrada.queryParameters['categoriaId'], 2);
    expect(filtrada.queryParameters['page'], 0);
    expect(find.text('No hay movimientos para estos filtros.'), findsOneWidget);

    // El chip queda activo con el nombre y se puede quitar.
    expect(find.text('Ocio y Recreación'), findsOneWidget);
    await tester.tap(find.byTooltip('Quitar categoría'));
    await tester.pumpAndSettle();

    final RequestOptions limpia = adapter.requests.lastWhere(
      (RequestOptions r) => r.path.endsWith('/movimientos/paginados/me'),
    );
    expect(limpia.queryParameters.containsKey('categoriaId'), isFalse);
    expect(find.text('Cine'), findsOneWidget);
  });

  testWidgets('editar un movimiento actualiza la lista y el saldo', (
    WidgetTester tester,
  ) async {
    int saldoLlamadas = 0;
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        saldoLlamadas += 1;
        return saldoResponse(saldo: saldoLlamadas == 1 ? -12500 : -13000);
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            movimientoJson(
              id: 1,
              monto: -12500,
              descripcion: 'Supermercado',
            ),
          ],
          'currentPage': 0,
          'totalItems': 1,
          'totalPages': 1,
        });
      }
      if (options.path.endsWith('/categorias/sugerencia')) {
        expect(options.queryParameters['texto'], 'Supermercado editado');
        return jsonResponse(<String, Object?>{
          'texto': 'Supermercado editado',
          'sugerencias': <Object?>[
            <String, Object?>{
              'categoriaId': 1,
              'codigo': 'ALIMENTACION_BASE',
              'nombre': 'Alimentación Básica',
              'confianza': 0.9,
              'motivo': 'PALABRA_CLAVE',
            },
          ],
          'ambigua': false,
        });
      }
      if (options.method == 'PUT' &&
          options.path.endsWith('/movimientos/1')) {
        expect(jsonBodyOf(options), <String, Object?>{
          'monto': 13000,
          'descripcion': 'Supermercado editado',
          'categoriaId': 1,
        });
        return jsonResponse(
          movimientoJson(
            id: 1,
            monto: -13000,
            descripcion: 'Supermercado editado',
          ),
        );
      }
      fail('petición inesperada: ${options.method} ${options.path}');
    };

    await abrirMovimientos(tester);
    expect(find.text('Supermercado'), findsOneWidget);

    await tester.tap(find.text('Supermercado'));
    await tester.pumpAndSettle();
    expect(find.text('Editar movimiento'), findsOneWidget);
    // Precarga del formulario (tipo fijo, monto absoluto, categoría).
    expect(find.text('Supermercado'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Monto'),
          )
          .controller!
          .text,
      '12.500',
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Descripción'),
      'Supermercado editado',
    );
    await tester.pump(const Duration(milliseconds: 401));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monto'),
      '13000',
    );
    await tester.tap(find.text('Guardar movimiento'));
    await tester.pumpAndSettle();

    // De vuelta a la lista con el ítem reconciliado y el saldo refrescado.
    expect(find.text('Supermercado editado'), findsOneWidget);
    expect(find.text(r'-$13.000'), findsOneWidget);
    expect(saldoLlamadas, 2);
  });

  testWidgets('swipe + confirmación elimina el movimiento y refresca saldo', (
    WidgetTester tester,
  ) async {
    int saldoLlamadas = 0;
    bool eliminado = false;
    adapter.handler = (RequestOptions options) async {
      final ResponseBody? base = baseGet(options);
      if (base != null) {
        return base;
      }
      if (options.path.endsWith('/saldos/me')) {
        saldoLlamadas += 1;
        return saldoResponse(saldo: 0);
      }
      if (options.path.endsWith('/movimientos/paginados/me')) {
        return jsonResponse(<String, Object?>{
          'content': <Object?>[
            if (!eliminado)
              movimientoJson(id: 1, monto: -12500, descripcion: 'Supermercado'),
          ],
          'currentPage': 0,
          'totalItems': eliminado ? 0 : 1,
          'totalPages': eliminado ? 0 : 1,
        });
      }
      if (options.method == 'DELETE' &&
          options.path.endsWith('/movimientos/1')) {
        eliminado = true;
        return ResponseBody.fromString('', 204);
      }
      fail('petición inesperada: ${options.method} ${options.path}');
    };

    await abrirMovimientos(tester);
    expect(find.text('Supermercado'), findsOneWidget);

    await tester.drag(find.text('Supermercado'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar movimiento?'), findsOneWidget);

    // Cancelar no borra nada.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Supermercado'), findsOneWidget);
    expect(eliminado, isFalse);

    // Confirmar elimina y refresca el saldo.
    await tester.drag(find.text('Supermercado'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Supermercado'), findsNothing);
    expect(eliminado, isTrue);
    expect(saldoLlamadas, 2);
  });
}
