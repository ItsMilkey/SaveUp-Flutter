import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:saveup_app/app/router.dart';
import 'package:saveup_app/app/theme.dart';
import 'package:saveup_app/core/network/api_client.dart';
import 'package:saveup_app/core/network/server_warmup.dart';
import 'package:saveup_app/core/network/session_events.dart';
import 'package:saveup_app/core/network/token_store.dart';
import 'package:saveup_app/core/time/business_month.dart';
import 'package:saveup_app/features/app_version/data/app_version_sources.dart';
import 'package:saveup_app/features/app_version/domain/app_platform.dart';

import 'package:saveup_app/features/inicio/data/quick_access_preferences.dart';

import 'fake_http_adapter.dart';

const String baseUrl = 'http://localhost:8080/api/v1';

/// Arma la app completa (router + splash + providers) sobre un Dio falso,
/// tokens en memoria y versión compilada fija `1.2.0`.
ProviderScope testApp({
  required FakeHttpAdapter adapter,
  required InMemoryTokenStore tokenStore,
  SessionEvents? sessionEvents,
  QuickAccessPreferences? quickAccessPreferences,
}) {
  return ProviderScope(
    overrides: [
      quickAccessPreferencesProvider.overrideWithValue(
        quickAccessPreferences ?? InMemoryQuickAccessPreferences(),
      ),
      dioProvider.overrideWith(
        (Ref ref) =>
            Dio(BaseOptions(baseUrl: baseUrl))..httpClientAdapter = adapter,
      ),
      refreshDioProvider.overrideWith(
        (Ref ref) =>
            Dio(BaseOptions(baseUrl: baseUrl))..httpClientAdapter = adapter,
      ),
      tokenStoreProvider.overrideWith((Ref ref) => tokenStore),
      // El calentamiento del backend se prueba aparte
      // (`test/core/network/server_warmup_test.dart`): en el resto de la suite
      // el servidor se considera despierto y no hay sondeo extra.
      backendProbeProvider.overrideWith(
        (Ref ref) => ({required Duration timeout}) async {},
      ),
      if (sessionEvents != null)
        sessionEventsProvider.overrideWith((Ref ref) => sessionEvents),
      appVersionReaderProvider.overrideWith((Ref ref) {
        return () async => '1.2.0';
      }),
      appPlatformProvider.overrideWith((Ref ref) => AppPlatform.android),
    ],
    child: Consumer(
      builder: (BuildContext context, WidgetRef ref, _) {
        return MaterialApp.router(
          title: 'SaveUp',
          theme: AppTheme.light(),
          routerConfig: ref.watch(routerProvider),
        );
      },
    ),
  );
}

/// Respuesta estándar de `GET /app/version` al día (sin bloqueos ni
/// sugerencias).
ResponseBody versionResponse() => jsonResponse(<String, Object?>{
  'actualizacionObligatoria': false,
  'actualizacionSugerida': false,
  'mensaje': '',
  'urlTienda': 'https://play.google.com/apps',
  'versionTerminos': 'v1.2',
  'versionPrivacidad': 'v1',
});

/// Respuesta estándar de `GET /saldos/me`.
ResponseBody saldoResponse({num saldo = 0}) =>
    jsonResponse(<String, Object?>{'saldo': saldo});

/// Página vacía de `GET /movimientos/paginados/me`.
ResponseBody paginaVaciaResponse() => jsonResponse(<String, Object?>{
  'content': <Object?>[],
  'currentPage': 0,
  'totalItems': 0,
  'totalPages': 0,
});

/// Respuesta mínima de `GET /planes/{mes}` para el resumen de Inicio.
///
/// Incluye el bloque `resumen` aunque no exista plan, igual que el contrato.
ResponseBody planResumenResponse({
  num ingresoReal = 0,
  num gastoRealTotal = 0,
  num disponibleReal = 0,
  bool existe = false,
  String modo = 'INGRESO_REFERENCIA',
  num? saldoActual,
  num? libre,
  List<Map<String, Object?>> grupos = const <Map<String, Object?>>[],
  List<Map<String, Object?>> partidas = const <Map<String, Object?>>[],
}) => jsonResponse(<String, Object?>{
  'mes': BusinessMonth.fromInstant(DateTime.now()).toString(),
  'existe': existe,
  'modo': modo,
  'saldoActual': saldoActual,
  'ingresoReferencia': null,
  'resumen': <String, Object?>{
    'planificadoTotal': 0,
    'remanenteLibre': libre,
    'margenSeguridadPct': null,
    'excedeIngreso': false,
    'ingresoReal': ingresoReal,
    'gastoRealTotal': gastoRealTotal,
    'disponibleReal': disponibleReal,
    'ahorroRegistrado': 0,
    'sinPlanificar': <String, Object?>{
      'monto': 0,
      'movimientos': 0,
      'porMotivo': <Object?>[],
    },
  },
  'porCategoria': <Object?>[],
  'partidas': partidas,
  'repartoPorTipo': <Object?>[],
  'grupos': grupos,
  'avisos': <Object?>[],
});

class InMemoryQuickAccessPreferences implements QuickAccessPreferences {
  final Map<String, List<QuickAccess>> entries = <String, List<QuickAccess>>{};

  @override
  Future<List<QuickAccess>> read(String account) async =>
      entries[account] ?? defaultQuickAccesses;

  @override
  Future<void> write(String account, List<QuickAccess> entries) async {
    this.entries[account] = List<QuickAccess>.unmodifiable(entries);
  }
}
