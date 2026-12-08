import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/features/colaboraciones/domain/colaboracion.dart';
import 'package:saveup_app/features/colaboraciones/presentation/actividad_controller.dart';

ActividadColaborativa _evento({
  required bool accionRequerida,
  required bool leida,
}) => ActividadColaborativa(
  id: 1,
  tipo: 'INVITACION',
  tipoRecurso: 'META',
  recursoId: 1,
  accionRequerida: accionRequerida,
  leida: leida,
  creadoEn: DateTime.utc(2026, 12, 1),
);

void main() {
  test('cuenta acción requerida y no leídas', () {
    final int pendientes = actividadPendiente(<ActividadColaborativa>[
      _evento(accionRequerida: true, leida: true),
      _evento(accionRequerida: false, leida: false),
      _evento(accionRequerida: true, leida: false),
      _evento(accionRequerida: false, leida: true),
    ]);

    expect(pendientes, 3);
  });

  test('sin eventos no hay pendientes', () {
    expect(actividadPendiente(const <ActividadColaborativa>[]), 0);
  });
}
