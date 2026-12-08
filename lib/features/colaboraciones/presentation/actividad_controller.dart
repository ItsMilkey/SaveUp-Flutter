import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controllers.dart';
import '../data/dio_colaboraciones_repository.dart';
import '../domain/colaboracion.dart';

/// Actividad del usuario para la campana de Inicio.
///
/// Es una lectura liviana (`GET /colaboraciones/actividad/me`): no arrastra el
/// snapshot completo de cinco peticiones. Se reconstruye al cambiar de cuenta.
final FutureProvider<List<ActividadColaborativa>> actividadProvider =
    FutureProvider<List<ActividadColaborativa>>((Ref ref) {
      ref.watch(authSessionProvider);
      return ref.read(colaboracionesRepositoryProvider).listarActividad();
    });

/// Eventos que cuentan como pendientes en la campana.
///
/// Un evento con `accionRequerida` sigue pendiente aunque se haya leído; uno
/// leído y sin acción ya no suma.
int actividadPendiente(List<ActividadColaborativa> eventos) =>
    eventos.where((ActividadColaborativa evento) {
      return evento.accionRequerida || !evento.leida;
    }).length;
