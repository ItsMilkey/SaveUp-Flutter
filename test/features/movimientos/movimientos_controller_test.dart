import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/errors/app_failure.dart';
import 'package:saveup_app/core/time/calendar_date.dart';
import 'package:saveup_app/features/auth/domain/user_profile.dart';
import 'package:saveup_app/features/auth/presentation/auth_controllers.dart';
import 'package:saveup_app/features/movimientos/data/dio_movimientos_repository.dart';
import 'package:saveup_app/features/movimientos/data/dio_saldos_repository.dart';
import 'package:saveup_app/features/movimientos/domain/movimiento.dart';
import 'package:saveup_app/features/movimientos/domain/movimiento_filtro.dart';
import 'package:saveup_app/features/movimientos/domain/movimiento_tipo.dart';
import 'package:saveup_app/features/movimientos/domain/movimientos_repository.dart';
import 'package:saveup_app/features/movimientos/domain/saldos_repository.dart';
import 'package:saveup_app/features/movimientos/presentation/movimientos_controller.dart';

class _PendingPage {
  _PendingPage(this.filtro, this.page);

  final MovimientoFiltro filtro;
  final int page;
  final Completer<PaginaMovimientos> completer = Completer<PaginaMovimientos>();
}

class _MovimientosFake implements MovimientosRepository {
  final List<_PendingPage> requests = <_PendingPage>[];

  @override
  Future<PaginaMovimientos> pagina({
    required MovimientoFiltro filtro,
    required int page,
    int size = 50,
  }) {
    final _PendingPage request = _PendingPage(filtro, page);
    requests.add(request);
    return request.completer.future;
  }

  @override
  Future<void> eliminar(int id) async {}

  @override
  Future<Movimiento> editar({
    required int id,
    Decimal? monto,
    String? descripcion,
    int? categoriaId,
    int? partidaId,
    bool desvincularPartida = false,
  }) => throw UnimplementedError();

  @override
  Future<void> registrar({
    required Decimal monto,
    required String descripcion,
    required MovimientoTipo tipo,
    int? categoriaId,
    int? partidaId,
  }) async {}
}

class _SaldosFake implements SaldosRepository {
  Future<Decimal>? pendiente;

  @override
  Future<Decimal> saldoActual() async => pendiente ?? Decimal.zero;
}

PaginaMovimientos pagina(int id, {int currentPage = 0, int totalPages = 1}) {
  return PaginaMovimientos(
    content: <Movimiento>[
      Movimiento(
        id: id,
        monto: Decimal.fromInt(-100),
        descripcion: 'Movimiento $id',
        fecha: DateTime.utc(2026),
        tipo: MovimientoTipo.gastoGeneral,
      ),
    ],
    currentPage: currentPage,
    totalItems: totalPages,
    totalPages: totalPages,
  );
}

void main() {
  late _MovimientosFake movimientos;
  late _SaldosFake saldos;
  late ProviderContainer container;

  setUp(() {
    movimientos = _MovimientosFake();
    saldos = _SaldosFake();
    container = ProviderContainer(
      overrides: [
        movimientosRepositoryProvider.overrideWithValue(movimientos),
        saldosRepositoryProvider.overrideWithValue(saldos),
      ],
    );
    addTearDown(container.dispose);
  });

  test('descarta saldo y página que llegan tras el fin de la sesión', () async {
    final auth = container.read(authSessionProvider.notifier);
    auth.adoptSession(
      UserProfile(
        rut: '12345678-5',
        nombre: 'Ana',
        apellido: 'Prueba',
        email: 'ana@example.cl',
        fechaRegistro: DateTime.utc(2026),
      ),
    );
    final Completer<Decimal> saldoAnterior = Completer<Decimal>();
    saldos.pendiente = saldoAnterior.future;
    final Future<void> cargaAnterior = container
        .read(movimientosProvider.notifier)
        .asegurarInicializado();

    auth.markSessionExpired();
    saldoAnterior.complete(Decimal.fromInt(500000));
    movimientos.requests.first.completer.complete(pagina(1));
    await cargaAnterior;
    final MovimientosState cerrado = container.read(movimientosProvider);
    expect(cerrado.saldo, isNull);
    expect(cerrado.items, isEmpty);
    expect(cerrado.inicializado, isFalse);
  });

  test(
    'ignora resultado y error de cargas anteriores al último filtro',
    () async {
      final MovimientosController controller = container.read(
        movimientosProvider.notifier,
      );
      final Future<void> inicial = controller.inicializar();
      expect(movimientos.requests, hasLength(1));

      controller.setTipo(MovimientoTipo.gastoGeneral);
      expect(movimientos.requests, hasLength(2));
      expect(movimientos.requests.first.filtro.tipo, isNull);
      expect(
        movimientos.requests.last.filtro.tipo,
        MovimientoTipo.gastoGeneral,
      );

      movimientos.requests.last.completer.complete(pagina(2));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(movimientosProvider).items.single.id, 2);

      movimientos.requests.first.completer.completeError(
        const NetworkFailure(),
      );
      await inicial;
      expect(container.read(movimientosProvider).items.single.id, 2);
      expect(container.read(movimientosProvider).errorPagina, isNull);
      expect(
        container.read(movimientosProvider).filtro.tipo,
        MovimientoTipo.gastoGeneral,
      );
    },
  );

  test('setCategoria conserva fechas y tipo y vuelve a la página 0', () async {
    final MovimientosController controller = container.read(
      movimientosProvider.notifier,
    );
    final Future<void> inicial = controller.inicializar();
    movimientos.requests[0].completer.complete(pagina(1));
    await inicial;

    controller.setDesde(CalendarDate(2026, 1, 1));
    controller.setHasta(CalendarDate(2026, 1, 31));
    controller.setTipo(MovimientoTipo.gastoGeneral);
    controller.setCategoria(7);

    final MovimientoFiltro filtro = movimientos.requests.last.filtro;
    expect(movimientos.requests.last.page, 0);
    expect(filtro.categoriaId, 7);
    expect(filtro.desde, CalendarDate(2026, 1, 1));
    expect(filtro.hasta, CalendarDate(2026, 1, 31));
    expect(filtro.tipo, MovimientoTipo.gastoGeneral);

    controller.setCategoria(null);
    expect(movimientos.requests.last.filtro.categoriaId, isNull);
    expect(movimientos.requests.last.filtro.desde, CalendarDate(2026, 1, 1));
  });

  test('asegurarInicializado no repite la carga si ya hay datos', () async {
    final MovimientosController controller = container.read(
      movimientosProvider.notifier,
    );
    final Future<void> inicial = controller.asegurarInicializado();
    expect(movimientos.requests, hasLength(1));
    movimientos.requests[0].completer.complete(pagina(1));
    await inicial;

    await controller.asegurarInicializado();
    expect(movimientos.requests, hasLength(1));
  });

  test('refresh más reciente invalida una página pendiente', () async {
    final MovimientosController controller = container.read(
      movimientosProvider.notifier,
    );
    final Future<void> inicial = controller.inicializar();
    movimientos.requests[0].completer.complete(pagina(1, totalPages: 2));
    await inicial;

    final Future<void> cargarMas = controller.cargarMas();
    expect(movimientos.requests.last.page, 1);
    final Future<void> refrescar = controller.refrescar();
    expect(movimientos.requests.last.page, 0);

    movimientos.requests.last.completer.complete(pagina(3));
    await refrescar;
    movimientos.requests[1].completer.complete(
      pagina(2, currentPage: 1, totalPages: 2),
    );
    await cargarMas;

    expect(container.read(movimientosProvider).items.map((m) => m.id), <int>[
      3,
    ]);
    expect(container.read(movimientosProvider).page, 0);
  });
}
