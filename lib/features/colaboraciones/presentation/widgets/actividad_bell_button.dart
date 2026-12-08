import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../data/dio_colaboraciones_repository.dart';
import '../../domain/colaboracion.dart';
import '../actividad_controller.dart';
import '../actividad_labels.dart';
import '../colaboraciones_controller.dart';

/// Campana de Inicio: conteo de actividad pendiente y hoja con lo reciente.
///
/// El conteo sale de [`actividadProvider`] (`accionRequerida || !leida`), no
/// del snapshot completo de Colaboraciones.
class ActividadBellButton extends ConsumerWidget {
  const ActividadBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<ActividadColaborativa>> actividad = ref.watch(
      actividadProvider,
    );
    final int pendientes = actividad.maybeWhen(
      data: actividadPendiente,
      orElse: () => 0,
    );
    return NeoNotificationButton(
      count: pendientes,
      tooltip: 'Notificaciones',
      onPressed: () {
        ref.invalidate(actividadProvider);
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useRootNavigator: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => const _ActividadSheet(),
        );
      },
    );
  }
}

class _ActividadSheet extends ConsumerStatefulWidget {
  const _ActividadSheet();

  @override
  ConsumerState<_ActividadSheet> createState() => _ActividadSheetState();
}

class _ActividadSheetState extends ConsumerState<_ActividadSheet> {
  /// Id del evento que se está marcando como leído; bloquea dobles toques.
  int? _marcando;

  Future<void> _abrir(ActividadColaborativa evento) async {
    if (_marcando != null) {
      return;
    }
    final GoRouter router = GoRouter.of(context);
    if (!evento.leida) {
      setState(() => _marcando = evento.id);
      try {
        await ref
            .read(colaboracionesRepositoryProvider)
            .marcarActividadLeida(evento.id);
      } on AppFailure catch (failure) {
        if (!mounted) {
          return;
        }
        setState(() => _marcando = null);
        NeoSnackbar.show(
          context,
          failureMessage(failure),
          tone: NeoSnackbarTone.danger,
        );
        return;
      }
      ref.invalidate(actividadProvider);
      ref.invalidate(colaboracionesProvider);
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
    router.push(AppRoutes.colaboraciones);
  }

  void _verTodo() {
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(AppRoutes.colaboraciones);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<ActividadColaborativa>> actividad = ref.watch(
      actividadProvider,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text('Notificaciones', style: theme.textTheme.titleLarge),
                ),
                TextButton(
                  onPressed: actividad.hasValue ? _verTodo : null,
                  child: const Text('Ver todo'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: actividad.when(
              loading: () => const NeoLoading(
                message: 'Cargando actividad…',
                rows: 3,
              ),
              error: (Object error, StackTrace _) => SingleChildScrollView(
                child: NeoErrorState(
                  message: failureMessage(
                    error is AppFailure ? error : const UnknownFailure(),
                  ),
                  onRetry: () => ref.invalidate(actividadProvider),
                ),
              ),
              data: (List<ActividadColaborativa> eventos) {
                if (eventos.isEmpty) {
                  return const SingleChildScrollView(
                    child: NeoEmptyState(
                      title: 'Sin notificaciones',
                      message:
                          'Cuando alguien te invite o registre un movimiento '
                          'en un recurso compartido, aparecerá aquí.',
                      icon: Icons.notifications_none_outlined,
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  itemCount: eventos.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (BuildContext _, int index) {
                    final ActividadColaborativa evento = eventos[index];
                    return _ActividadFila(
                      evento: evento,
                      enviando: _marcando == evento.id,
                      onTap: _marcando == null
                          ? () => _abrir(evento)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActividadFila extends StatelessWidget {
  const _ActividadFila({
    required this.evento,
    required this.enviando,
    required this.onTap,
  });

  final ActividadColaborativa evento;
  final bool enviando;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final OperacionColaborativa? operacion = evento.operacion;
    final InvitacionColaborativa? invitacion = evento.invitacion;
    final String titulo =
        operacion?.descripcion ??
        invitacion?.nombreRecurso ??
        actividadLabel(evento.tipo);
    final String detalle = operacion != null
        ? '${operacion.registradoPor} · ${Money.formatClp(operacion.monto)}'
        : invitacion != null
        ? 'Invitación de ${invitacion.nombreCreador}'
        : actividadLabel(evento.tipo);

    return NeoSurface(
      density: AppDensity.list,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: evento.accionRequerida ? colors.accent : colors.secondary,
              borderRadius: AppRadii.smAll,
              border: Border.all(
                color: colors.border,
                width: AppBorders.regular,
              ),
            ),
            child: Icon(
              evento.accionRequerida
                  ? Icons.priority_high
                  : Icons.notifications_none,
              size: 20,
              color: colors.onAccentSurface,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '$detalle · ${_fecha(evento.creadoEn)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.muted,
                  ),
                ),
                if (evento.accionRequerida) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  const NeoBadge(
                    label: 'Requiere respuesta',
                    color: AppColors.yellow,
                    compact: true,
                  ),
                ] else if (!evento.leida) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  const NeoBadge(
                    label: 'Nueva',
                    color: AppColors.green,
                    compact: true,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (enviando)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(Icons.chevron_right, size: 20, color: colors.muted),
        ],
      ),
    );
  }
}

String _fecha(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
