import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/business_month.dart';
import '../../data/dio_plan_mensual_repository.dart';
import '../../domain/plan_calculo.dart';
import '../../domain/plan_mensual.dart';

final _planGuiaProvider = FutureProvider.autoDispose
    .family<PlanMensual, String>(
      (ref, mes) => ref.watch(planMensualRepositoryProvider).obtener(mes),
    );

/// Compara la guía guardada con la planificación del mes consultado.
class GuiaPresupuestoScreen extends ConsumerWidget {
  const GuiaPresupuestoScreen({super.key, this.planActual});

  final PlanMensual? planActual;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String mes =
        planActual?.mes ?? BusinessMonth.fromInstant(DateTime.now()).toString();
    final AsyncValue<PlanMensual> estado = planActual == null
        ? ref.watch(_planGuiaProvider(mes))
        : AsyncData(planActual!);
    return NeoScaffold(
      appBar: const NeoAppBar(title: 'Guía del presupuesto'),
      body: estado.when(
        loading: () => const NeoLoading(rows: 3),
        error: (error, _) => NeoErrorState(
          message: error is AppFailure
              ? failureMessage(error)
              : 'No se pudo cargar la guía.',
          onRetry: () => ref.invalidate(_planGuiaProvider(mes)),
        ),
        data: (plan) => _DetalleGuia(plan: plan),
      ),
    );
  }
}

class _DetalleGuia extends StatelessWidget {
  const _DetalleGuia({required this.plan});

  final PlanMensual plan;

  @override
  Widget build(BuildContext context) {
    final GuiaCalculo? guia = plan.calculo.guia;
    final Decimal? ingreso = plan.ingresoReferencia;
    final TextTheme text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        NeoSectionHeader(
          title: 'Mes ${plan.mes}',
          subtitle:
              'Compara lo que asignaste a tus partidas con los '
              'porcentajes que guardaste en Presupuesto.',
        ),
        NeoSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ingreso == null
                    ? 'Ingreso de referencia sin definir'
                    : 'Ingreso de referencia ${Money.formatClp(ingreso)}',
                style: text.titleMedium,
              ),
              if (ingreso == null || ingreso <= Decimal.zero)
                const Text(
                  'Define un ingreso mayor que cero en Planificación '
                  'para ver qué porcentaje representa cada monto asignado.',
                ),
              if (guia == null)
                const Text(
                  'Todavía no tienes una guía guardada en Presupuesto.',
                ),
              for (final fila in plan.calculo.repartoPorTipo) ...[
                const Divider(),
                Text(switch (fila.tipo) {
                  TipoPresupuesto.necesidad => 'Necesidades',
                  TipoPresupuesto.deseo => 'Deseos',
                  TipoPresupuesto.otros => 'Otros',
                  TipoPresupuesto.ahorro => 'Ahorro',
                }, style: text.titleSmall),
                Text('Planificado ${Money.formatClp(fila.planificado)}'),
                if (fila.porcentajeDelIngreso case final Decimal porcentaje)
                  Text('$porcentaje % del ingreso de referencia'),
                if (guia != null && fila.tipo == TipoPresupuesto.necesidad)
                  Text('Guía ${guia.necesidades} %')
                else if (guia != null && fila.tipo == TipoPresupuesto.deseo)
                  Text('Guía ${guia.deseos} %'),
              ],
              if (guia != null) ...[
                const Divider(),
                Text('Ahorro', style: text.titleSmall),
                Text('Guía ${guia.ahorro} %'),
                if (plan.modo == ModoPlan.ingresoReferencia &&
                    plan.calculo.resumen.margenSeguridadPct != null)
                  Text(
                    'Margen libre: ${plan.calculo.resumen.margenSeguridadPct} % '
                    'del ingreso de referencia',
                  ),
                const Text(
                  'El margen libre puede destinarse al ahorro. '
                  'El ahorro se registra al hacer un abono a una meta.',
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
