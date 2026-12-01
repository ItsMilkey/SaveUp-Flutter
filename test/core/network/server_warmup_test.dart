import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/errors/app_failure.dart';
import 'package:saveup_app/core/network/api_client.dart';
import 'package:saveup_app/core/network/server_warmup.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  late ProviderContainer container;
  late int probes;

  /// Política corta: el reintento se prueba sin esperar los minutos reales.
  const WarmupPolicy fast = WarmupPolicy(
    budget: Duration(milliseconds: 600),
    attemptTimeout: Duration(milliseconds: 50),
    retryPause: Duration(milliseconds: 5),
  );

  void montar({
    required Future<void> Function({required Duration timeout}) probe,
  }) {
    container = ProviderContainer(
      overrides: [
        warmupPolicyProvider.overrideWithValue(fast),
        backendProbeProvider.overrideWith((Ref ref) {
          return ({required Duration timeout}) {
            probes += 1;
            return probe(timeout: timeout);
          };
        }),
      ],
    );
    addTearDown(container.dispose);
    probes = 0;
  }

  test('si el backend responde a la primera, queda despierto', () async {
    montar(
      probe: ({required Duration timeout}) async {
        expect(timeout, fast.attemptTimeout);
      },
    );

    await container.read(serverWarmupProvider.notifier).ensureAwake();

    expect(container.read(serverWarmupProvider), isA<ServerWarmupAwake>());
    expect(probes, 1);
  });

  test('reintenta mientras la instancia sigue despertando', () async {
    montar(
      probe: ({required Duration timeout}) async {
        // Los dos primeros intentos encuentran la instancia en reposo.
        if (probes <= 2) {
          throw const TimeoutFailure();
        }
      },
    );

    final List<ServerWarmupState> estados = <ServerWarmupState>[];
    container.listen<ServerWarmupState>(
      serverWarmupProvider,
      (ServerWarmupState? _, ServerWarmupState next) => estados.add(next),
    );

    await container.read(serverWarmupProvider.notifier).ensureAwake();

    expect(container.read(serverWarmupProvider), isA<ServerWarmupAwake>());
    expect(probes, 3);
    expect(estados.whereType<ServerWarmupWaking>().map((w) => w.attempt), <int>[
      1,
      2,
      3,
    ]);
  });

  test('si se agota el presupuesto degrada sin lanzar', () async {
    montar(
      probe: ({required Duration timeout}) async {
        throw const NetworkFailure();
      },
    );

    await container
        .read(serverWarmupProvider.notifier)
        .ensureAwake()
        .timeout(const Duration(seconds: 5));

    final ServerWarmupState state = container.read(serverWarmupProvider);
    expect(state, isA<ServerWarmupUnreachable>());
    expect((state as ServerWarmupUnreachable).failure, isA<NetworkFailure>());
    expect(probes, greaterThan(1));
  });

  test('con el backend ya despierto no vuelve a sondear', () async {
    montar(probe: ({required Duration timeout}) async {});

    await container.read(serverWarmupProvider.notifier).ensureAwake();
    await container.read(serverWarmupProvider.notifier).ensureAwake();

    expect(container.read(serverWarmupProvider), isA<ServerWarmupAwake>());
    expect(probes, 1);
  });

  group('sondeo real (backendProbeProvider)', () {
    const String baseUrl = 'http://localhost:8080/api/v1';
    late FakeHttpAdapter adapter;
    late ProviderContainer probeContainer;

    void montarProbe() {
      adapter = FakeHttpAdapter();
      final Dio dio = Dio(BaseOptions(baseUrl: baseUrl))
        ..httpClientAdapter = adapter;
      probeContainer = ProviderContainer(
        overrides: [refreshDioProvider.overrideWith((Ref ref) => dio)],
      );
      addTearDown(probeContainer.dispose);
    }

    test('un 404 de `/` cuenta como servidor despierto', () async {
      montarProbe();
      adapter.handler = (RequestOptions options) async =>
          ResponseBody.fromString('No encontrado', 404);

      await probeContainer.read(backendProbeProvider)(
        timeout: const Duration(seconds: 1),
      );

      expect(adapter.requests.single.path, '/');
    });

    test('un 502 del borde todavía no es servidor listo', () async {
      montarProbe();
      adapter.handler = (RequestOptions options) async =>
          ResponseBody.fromString('Bad gateway', 502);

      await expectLater(
        probeContainer.read(backendProbeProvider)(
          timeout: const Duration(seconds: 1),
        ),
        throwsA(isA<ServerFailure>()),
      );
    });
  });
}
