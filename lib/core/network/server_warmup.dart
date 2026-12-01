import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_failure.dart';
import 'api_client.dart';
import 'dio_failure.dart';

/// Sondea el backend y termina apenas hubo una respuesta HTTP.
///
/// Lanza [AppFailure] si no hubo respuesta dentro de [timeout]; el llamador
/// decide si reintenta.
typedef BackendProbe = Future<void> Function({required Duration timeout});

/// Parámetros del calentamiento del backend.
///
/// Se inyectan para poder probar el reintento sin esperar minutos reales.
class WarmupPolicy {
  const WarmupPolicy({
    this.budget = const Duration(minutes: 4),
    this.attemptTimeout = const Duration(seconds: 85),
    this.retryPause = const Duration(seconds: 3),
  });

  /// Tiempo total que se espera a que el backend despierte.
  ///
  /// En el plan free de Render el cold start medido ronda los 3 minutos (logs
  /// de `keep_alive.yml`); 4 deja margen sin bloquear el arranque para siempre.
  final Duration budget;

  /// Tope por intento. Si la conexión queda retenida más que esto se reintenta:
  /// la instancia sigue despertando aunque la petición se corte.
  final Duration attemptTimeout;

  /// Pausa entre intentos.
  final Duration retryPause;
}

final Provider<WarmupPolicy> warmupPolicyProvider = Provider<WarmupPolicy>(
  (Ref ref) => const WarmupPolicy(),
);

/// Estado del calentamiento del backend (arranque de la app).
sealed class ServerWarmupState {
  const ServerWarmupState();
}

/// Aún no se ha sondeado.
class ServerWarmupIdle extends ServerWarmupState {
  const ServerWarmupIdle();
}

/// Esperando respuesta; [attempt] permite avisar que sigue despertando.
class ServerWarmupWaking extends ServerWarmupState {
  const ServerWarmupWaking({required this.attempt});

  final int attempt;
}

/// El backend respondió: el cold start terminó (o nunca hubo).
class ServerWarmupAwake extends ServerWarmupState {
  const ServerWarmupAwake();
}

/// Se agotó el presupuesto sin respuesta: se degrada, no se inventa nada.
class ServerWarmupUnreachable extends ServerWarmupState {
  const ServerWarmupUnreachable(this.failure);

  final AppFailure failure;
}

/// Sondeo real: `GET /` cuenta como "arriba" si responde algo distinto de 5xx.
///
/// `SecurityConfig` deja `/` público justamente para health checks; no tiene
/// controller y responde 404, que aquí basta: prueba que Spring está arriba.
/// Un 502/503 del borde de Render significa que la instancia aún arranca.
final Provider<BackendProbe> backendProbeProvider = Provider<BackendProbe>((
  Ref ref,
) {
  // Dio sin interceptor de sesión: el sondeo es público y ocurre antes del
  // login, así que no debe leer ni adjuntar tokens.
  final Dio dio = ref.watch(refreshDioProvider);
  return ({required Duration timeout}) async {
    final Response<String> response;
    try {
      response = await dio.get<String>(
        '/',
        options: Options(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: timeout,
          responseType: ResponseType.plain,
          headers: const <String, dynamic>{'Accept': '*/*'},
          validateStatus: (int? status) => status != null,
        ),
      );
    } on DioException catch (error) {
      throw failureFromDioException(error);
    }

    final int? status = response.statusCode;
    if (status != null && status >= 500) {
      // Mientras la instancia arranca, el borde de Render puede responder
      // 502/503: hubo respuesta, pero el backend todavía no está listo.
      throw const ServerFailure();
    }
  };
});

final NotifierProvider<ServerWarmupController, ServerWarmupState>
serverWarmupProvider =
    NotifierProvider<ServerWarmupController, ServerWarmupState>(
      ServerWarmupController.new,
    );

/// Espera a que el backend responda antes de pedirle nada real.
///
/// Existe porque el plan free de Render duerme la instancia a los 15 min de
/// inactividad: la primera petición puede tardar minutos y, sin esto, el
/// arranque caía en timeout y mostraba un error genérico.
class ServerWarmupController extends Notifier<ServerWarmupState> {
  @override
  ServerWarmupState build() => const ServerWarmupIdle();

  /// Nunca lanza: si se agota el presupuesto, deja
  /// [ServerWarmupUnreachable] para que la UI ofrezca reintentar.
  Future<void> ensureAwake() async {
    if (state is ServerWarmupAwake) {
      return;
    }

    final WarmupPolicy policy = ref.read(warmupPolicyProvider);
    final BackendProbe probe = ref.read(backendProbeProvider);
    final Stopwatch clock = Stopwatch()..start();
    AppFailure lastFailure = const NetworkFailure();
    int attempt = 0;

    while (clock.elapsed < policy.budget) {
      attempt += 1;
      state = ServerWarmupWaking(attempt: attempt);
      try {
        await probe(timeout: policy.attemptTimeout);
        state = const ServerWarmupAwake();
        return;
      } on AppFailure catch (failure) {
        lastFailure = failure;
      } on Object {
        lastFailure = const UnknownFailure(
          detail: 'No se pudo contactar al servidor.',
        );
      }

      if (clock.elapsed + policy.retryPause >= policy.budget) {
        break;
      }
      await Future<void>.delayed(policy.retryPause);
    }

    state = ServerWarmupUnreachable(lastFailure);
  }
}
