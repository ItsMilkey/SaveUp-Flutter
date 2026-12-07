/// Etiqueta legible para el tipo de actividad colaborativa del contrato.
String actividadLabel(String tipo) => switch (tipo) {
  'INVITACION' => 'Nueva invitación',
  'INVITACION_ACEPTADA' => 'Invitación aceptada',
  'INVITACION_RECHAZADA' => 'Invitación rechazada',
  'MOVIMIENTO_PENDIENTE' => 'Movimiento pendiente',
  'MOVIMIENTO_CONFIRMADO' => 'Movimiento confirmado',
  'MOVIMIENTO_RECHAZADO' => 'Movimiento rechazado',
  'CAMBIO_PENDIENTE' => 'Cambio pendiente',
  'CAMBIO_CONFIRMADO' => 'Cambio confirmado',
  _ => 'Actividad colaborativa',
};
