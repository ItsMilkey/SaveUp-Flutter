import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/money/money.dart';
import '../../../presupuesto/domain/plan_mensual.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import '../../../presupuesto/presentation/plan_labels.dart';

class ResumenPlanificacionCard extends ConsumerWidget {
  const ResumenPlanificacionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(resumenMesProvider);
    final PlanMensual? plan = estado.asData?.value;
    final Decimal? libre = plan?.calculo.resumen.remanenteLibre;
    final Decimal? margen = plan?.calculo.resumen.margenSeguridadPct;
    final theme = Theme.of(context);
    final colors = theme.extension<SaveUpColors>()!;
    final String detalle = switch (estado) {
      AsyncError() => 'Consulta tu planificación del mes.',
      _ when plan == null => 'Cargando planificación…',
      _ when !plan.existe => 'Organiza los gastos de este mes.',
      _ when libre == null =>
        'Planificado ${Money.formatClp(plan.calculo.resumen.planificadoTotal)}',
      _ when libre < Decimal.zero => 'Faltan ${Money.formatClp(libre.abs())}',
      _ => '${Money.formatClp(libre)} libres',
    };
    return NeoSurface(
      density: AppDensity.section,
      onTap: () => context.go(AppRoutes.plan),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NeoSectionHeader(title: 'Planificación del mes'),
          if (plan != null) Text(modoPlanLabel(plan.modo)),
          Text(
            detalle,
            style: theme.textTheme.titleLarge?.copyWith(
              color: libre != null && libre < Decimal.zero
                  ? colors.negativeText
                  : null,
            ),
          ),
          if (margen != null) ...[
            const SizedBox(height: AppSpacing.sm),
            NeoProgress(value: (1 - margen.toDouble() / 100).clamp(0, 1)),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  plan?.existe == false
                      ? 'Crear planificación'
                      : 'Ver planificación',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              const Icon(Icons.arrow_forward),
            ],
          ),
        ],
      ),
    );
  }
}
