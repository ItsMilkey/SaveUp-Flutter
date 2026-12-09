import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/time/calendar_date.dart';
import '../../auth/presentation/auth_controllers.dart';
import '../data/dio_movimientos_repository.dart';
import '../data/dio_saldos_repository.dart';
import '../domain/movimiento.dart';
import '../domain/movimiento_filtro.dart';
import '../domain/movimiento_tipo.dart';
import '../domain/movimientos_repository.dart';
import '../domain/saldos_repository.dart';

/// Estado del home: saldo, filtros y listado paginado.
class MovimientosState {
  const MovimientosState({
    this.saldo,
    this.cargandoSaldo = false,
    this.saldoError,
    this.filtro = const MovimientoFiltro(),
    this.items = const <Movimiento>[],
    this.page = 0,
    this.totalPages = 0,
    this.totalItems = 0,
    this.cargandoPagina = false,
    this.cargandoMas = false,
    this.errorPagina,
    this.inicializado = false,
  });

  final Decimal? saldo;
  final bool cargandoSaldo;
  final AppFailure? saldoError;

  final MovimientoFiltro filtro;
  final List<Movimiento> items;

  /// Última página cargada (base 0).
  final int page;
  final int totalPages;
  final int totalItems;

  final bool cargandoPagina;
  final bool cargandoMas;
  final AppFailure? errorPagina;

  /// `true` cuando ya se intentó la primera carga.
  final bool inicializado;

  bool get hayMas => page + 1 < totalPages;

  bool get vacio =>
      inicializado && !cargandoPagina && items.isEmpty && errorPagina == null;

  bool get filtrosActivos => !filtro.vacio;
}

final NotifierProvider<MovimientosController, MovimientosState>
movimientosProvider = NotifierProvider<MovimientosController, MovimientosState>(
  MovimientosController.new,
);

class MovimientosController extends Notifier<MovimientosState> {
  int _versionCargaPagina = 0;
  int _generacionSesion = 0;

  @override
  MovimientosState build() {
    ref.watch(authSessionProvider);
    ref.onDispose(() {
      _generacionSesion++;
      _versionCargaPagina++;
    });
    return const MovimientosState();
  }

  /// Carga inicial al montar el home (y al volver a entrar tras un login).
  Future<void> inicializar() async {
    if (state.inicializado && state.cargandoPagina) {
      return;
    }
    state = MovimientosState(filtro: state.filtro, cargandoSaldo: true);
    await Future.wait<void>(<Future<void>>[_cargarSaldo(), _cargarPagina(0)]);
  }

  /// Carga solo si todavía no hay datos.
  ///
  /// Inicio y Movimientos comparten este provider: Inicio inicializa y
  /// Movimientos no vuelve a pedir lo que ya está en memoria.
  Future<void> asegurarInicializado() {
    if (state.inicializado || state.cargandoPagina) {
      return Future<void>.value();
    }
    return inicializar();
  }

  /// Pull-to-refresh / volver de registrar: recarga saldo y primera página.
  Future<void> refrescar() async {
    state = MovimientosState(
      filtro: state.filtro,
      saldo: state.saldo,
      cargandoSaldo: true,
      cargandoPagina: true,
    );
    await Future.wait<void>(<Future<void>>[_cargarSaldo(), _cargarPagina(0)]);
  }

  void setDesde(CalendarDate? desde) {
    _aplicarFiltro(
      state.filtro.copyWith(desde: desde, limpiarDesde: desde == null),
    );
  }

  void setHasta(CalendarDate? hasta) {
    _aplicarFiltro(
      state.filtro.copyWith(hasta: hasta, limpiarHasta: hasta == null),
    );
  }

  void setTipo(MovimientoTipo? tipo) {
    _aplicarFiltro(
      state.filtro.copyWith(tipo: tipo, limpiarTipo: tipo == null),
    );
  }

  /// Filtro por categoría; conserva fechas y tipo.
  void setCategoria(int? categoriaId) {
    _aplicarFiltro(
      state.filtro.copyWith(
        categoriaId: categoriaId,
        limpiarCategoria: categoriaId == null,
      ),
    );
  }

  void limpiarFiltros() => _aplicarFiltro(const MovimientoFiltro());

  void _aplicarFiltro(MovimientoFiltro filtro) {
    state = MovimientosState(
      filtro: filtro,
      saldo: state.saldo,
      saldoError: state.saldoError,
    );
    unawaited(_cargarPagina(0));
  }

  /// Scroll cerca del final: pide la página siguiente si corresponde.
  Future<void> cargarMas() async {
    if (!state.hayMas || state.cargandoPagina || state.cargandoMas) {
      return;
    }
    await _cargarPagina(state.page + 1);
  }

  /// Reemplaza un ítem tras un `PUT` exitoso y refresca la tarjeta de saldo.
  void aplicarMovimientoActualizado(Movimiento actualizado) {
    state = _copy(
      items: <Movimiento>[
        for (final Movimiento item in state.items)
          item.id == actualizado.id ? actualizado : item,
      ],
    );
    unawaited(_cargarSaldo());
  }

  /// `DELETE /movimientos/{id}`: al 204 quita el ítem y refresca el saldo.
  ///
  /// Devuelve la falla si no se pudo borrar (la UI la muestra y cancela el
  /// gesto); `null` significa éxito.
  Future<AppFailure?> eliminarMovimiento(Movimiento movimiento) async {
    final int generacion = _generacionSesion;
    try {
      await ref.read(movimientosRepositoryProvider).eliminar(movimiento.id);
    } on AppFailure catch (failure) {
      return failure;
    }
    if (generacion != _generacionSesion) {
      return null;
    }
    state = _copy(
      items: <Movimiento>[
        for (final Movimiento item in state.items)
          if (item.id != movimiento.id) item,
      ],
      totalItems: state.totalItems > 0 ? state.totalItems - 1 : 0,
    );
    await _cargarSaldo();
    return null;
  }

  Future<void> _cargarSaldo() async {
    final int generacion = _generacionSesion;
    final SaldosRepository repository = ref.read(saldosRepositoryProvider);
    try {
      final Decimal saldo = await repository.saldoActual();
      if (generacion != _generacionSesion) {
        return;
      }
      state = _copy(saldo: saldo, saldoError: null, cargandoSaldo: false);
    } on AppFailure catch (failure) {
      if (generacion != _generacionSesion) {
        return;
      }
      state = _copy(saldoError: failure, cargandoSaldo: false);
    }
  }

  Future<void> _cargarPagina(int page) async {
    final MovimientoFiltro filtro = state.filtro;
    final int version = ++_versionCargaPagina;
    final MovimientosRepository repository = ref.read(
      movimientosRepositoryProvider,
    );
    state = _copy(
      cargandoPagina: page == 0,
      cargandoMas: page > 0,
      errorPagina: null,
    );
    try {
      final PaginaMovimientos resultado = await repository.pagina(
        filtro: filtro,
        page: page,
      );
      if (version != _versionCargaPagina) {
        return;
      }
      final Set<int> ids = <int>{
        for (final Movimiento item in state.items) item.id,
      };
      final List<Movimiento> nuevos = <Movimiento>[
        if (page == 0)
          ...resultado.content
        else
          ...resultado.content.where((Movimiento m) => !ids.contains(m.id)),
      ];
      state = _copy(
        items: nuevos,
        page: resultado.currentPage,
        totalPages: resultado.totalPages,
        totalItems: resultado.totalItems,
        cargandoPagina: false,
        cargandoMas: false,
        inicializado: true,
        errorPagina: null,
      );
    } on AppFailure catch (failure) {
      if (version != _versionCargaPagina) {
        return;
      }
      state = _copy(
        cargandoPagina: false,
        cargandoMas: false,
        inicializado: true,
        errorPagina: failure,
      );
    }
  }

  /// Reemplaza campos conservando el resto del estado.
  ///
  /// Los campos de error usan un centinela para distinguir "no tocar" de
  /// "limpiar a null".
  MovimientosState _copy({
    Object? saldo = _sinCambio,
    Object? saldoError = _sinCambio,
    bool? cargandoSaldo,
    List<Movimiento>? items,
    int? page,
    int? totalPages,
    int? totalItems,
    bool? cargandoPagina,
    bool? cargandoMas,
    Object? errorPagina = _sinCambio,
    bool? inicializado,
  }) {
    return MovimientosState(
      saldo: identical(saldo, _sinCambio) ? state.saldo : saldo as Decimal?,
      saldoError: identical(saldoError, _sinCambio)
          ? state.saldoError
          : saldoError as AppFailure?,
      cargandoSaldo: cargandoSaldo ?? state.cargandoSaldo,
      filtro: state.filtro,
      items: items ?? state.items,
      page: page ?? state.page,
      totalPages: totalPages ?? state.totalPages,
      totalItems: totalItems ?? state.totalItems,
      cargandoPagina: cargandoPagina ?? state.cargandoPagina,
      cargandoMas: cargandoMas ?? state.cargandoMas,
      errorPagina: identical(errorPagina, _sinCambio)
          ? state.errorPagina
          : errorPagina as AppFailure?,
      inicializado: inicializado ?? state.inicializado,
    );
  }

  static const Object _sinCambio = Object();
}
