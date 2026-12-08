import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/network/server_warmup.dart';
import '../../app_version/presentation/app_version_controller.dart';
import 'auth_brand_hero.dart';
import 'auth_controllers.dart';

/// Arranque de la app.
///
/// 0. Espera a que el backend responda. En el plan free de Render la instancia
///    duerme a los 15 min y el primer request paga el cold start: aquí se
///    absorbe con presupuesto largo y aviso explícito, en vez de caer en
///    timeout.
/// 1. Consulta `GET /app/version` **antes de cualquier login**; si la
///    actualización es obligatoria, se muestra la pantalla bloqueante.
/// 2. Valida la sesión guardada (`GET /usuarios/me`): el router lleva a
///    `/home` o a `/login` según el resultado.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  /// A partir de aquí se avisa que el servidor está despertando: una espera
  /// corta es normal y no merece explicación.
  static const Duration _wakingHintDelay = Duration(seconds: 5);

  AppFailure? _startupFailure;
  bool _running = false;
  bool _waking = false;
  Timer? _wakingTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _wakingTimer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (_running) {
      return;
    }
    _running = true;
    setState(() {
      _startupFailure = null;
      _waking = false;
    });

    _wakingTimer?.cancel();
    _wakingTimer = Timer(_wakingHintDelay, () {
      if (mounted && _running) {
        setState(() => _waking = true);
      }
    });

    await ref.read(serverWarmupProvider.notifier).ensureAwake();
    final ServerWarmupState warmup = ref.read(serverWarmupProvider);
    _wakingTimer?.cancel();

    if (warmup is ServerWarmupUnreachable) {
      setState(() {
        _startupFailure = warmup.failure;
        _running = false;
      });
      return;
    }

    await ref.read(appVersionProvider.notifier).check();
    final AppVersionState version = ref.read(appVersionProvider);
    if (version is AppVersionBlocked) {
      // El router redirige a la pantalla bloqueante; sin más peticiones.
      return;
    }

    final AppFailure? failure = await ref
        .read(authSessionProvider.notifier)
        .bootstrap();
    if (failure != null) {
      setState(() {
        _startupFailure = failure;
        _running = false;
      });
      return;
    }
    _running = false;
    // El estado de sesión cambió: el router navega a `/home` o `/login`.
  }

  @override
  Widget build(BuildContext context) {
    final AppFailure? failure = _startupFailure;
    return NeoScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const AuthBrandHero(),
                const SizedBox(height: AppSpacing.xl),
                if (failure == null)
                  _Loading(waking: _waking)
                else
                  NeoErrorState(
                    title: _failureTitle(failure),
                    message: _failureMessage(failure),
                    onRetry: _start,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Un timeout o un fallo de red al arrancar casi siempre significa que la
  /// instancia seguía en reposo; conviene decirlo sin tecnicismos.
  String _failureTitle(AppFailure failure) {
    return switch (failure) {
      TimeoutFailure() || NetworkFailure() => 'El servidor está despertando',
      _ => 'No pudimos iniciar',
    };
  }

  String _failureMessage(AppFailure failure) {
    return switch (failure) {
      TimeoutFailure() || NetworkFailure() =>
        'Estaba saliendo del modo reposo y tardó más de lo previsto. '
            'Espera unos segundos y reintenta.',
      _ => failureMessage(failure),
    };
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.waking});

  final bool waking;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    return Semantics(
      label: waking ? 'Despertando el servidor' : 'Preparando tu cuenta',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const LinearProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
            Text(
              waking ? 'Despertando el servidor…' : 'Preparando tu cuenta…',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (waking) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'La instancia estaba en reposo; esto puede tardar un par de '
                'minutos. No cierres la app.',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
