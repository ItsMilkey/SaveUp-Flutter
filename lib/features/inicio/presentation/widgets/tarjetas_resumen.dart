import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../app/routes.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/calendar_date.dart';
import '../../../../core/time/time_zones.dart';
import '../../../deudas/domain/deuda.dart';
import '../../../deudas/presentation/deudas_controller.dart';
import '../../../metas/domain/meta_ahorro.dart';
import '../../../metas/presentation/controllers/metas_controller.dart';
import '../../../presupuesto/domain/plan_calculo.dart';
import '../../../presupuesto/domain/plan_mensual.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import '../../../presupuesto/presentation/plan_labels.dart';
import '../../data/quick_access_preferences.dart';

/// Meta de ahorro destacada para Inicio (D-C).
///
/// Gana la meta con fecha límite futura más próxima; si ninguna tiene fecha,
/// la primera con objetivo; si no hay metas con objetivo, `null`.
MetaAhorro? metaDestacada(List<MetaAhorro> metas, CalendarDate hoy) {
  MetaAhorro? conFecha;
  CalendarDate? limiteElegida;
  for (final MetaAhorro meta in metas) {
    final CalendarDate? limite = meta.fechaLimite;
    if (limite == null || limite.compareTo(hoy) < 0) {
      continue;
    }
    if (limiteElegida == null || limite.compareTo(limiteElegida) < 0) {
      limiteElegida = limite;
      conFecha = meta;
    }
  }
  if (conFecha != null) {
    return conFecha;
  }
  for (final MetaAhorro meta in metas) {
    if (meta.montoObjetivo != null) {
      return meta;
    }
  }
  return null;
}

/// Hoy en la zona del negocio (no en la del dispositivo).
CalendarDate _hoy() {
  final tz.TZDateTime ahora = tz.TZDateTime.now(businessTimeZone);
  return CalendarDate(ahora.year, ahora.month, ahora.day);
}

/// Superficie adaptable para una ficha del mes o una meta seleccionada.
class TarjetasResumen extends StatelessWidget {
  const TarjetasResumen({super.key, required this.entry});

  final QuickAccess entry;

  @override
  Widget build(BuildContext context) {
    return NeoSurface(
      padding: EdgeInsets.zero,
      density: AppDensity.list,
      child: switch (entry.type) {
        QuickAccessType.goal => _TarjetaMeta(goalId: entry.resourceId),
        QuickAccessType.income => const _TarjetaImporte(expenses: false),
        QuickAccessType.expenses => const _TarjetaImporte(expenses: true),
        QuickAccessType.debt => _TarjetaDeuda(id: entry.resourceId!),
        QuickAccessType.planFree ||
        QuickAccessType.planMargin ||
        QuickAccessType.planBudget ||
        QuickAccessType.planGroup ||
        QuickAccessType.planItem => _TarjetaPlan(entry: entry),
        QuickAccessType.monthly => const Wrap(
          spacing: AppSpacing.xs,
          children: <Widget>[
            _TarjetaImporte(expenses: false),
            _TarjetaImporte(expenses: true),
          ],
        ),
      },
    );
  }
}

class _TarjetaMeta extends ConsumerWidget {
  const _TarjetaMeta({required this.goalId});

  final int? goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final AsyncValue<List<MetaAhorro>> metas = ref.watch(metasProvider);

    return metas.when(
      loading: () => _SummaryColumn(
        label: 'Meta de ahorro',
        icon: Icons.savings_outlined,
        accent: colors.tertiary,
        value: const _ValorCargando(),
      ),
      error: (Object error, StackTrace _) => _SummaryColumn(
        label: 'Meta de ahorro',
        icon: Icons.savings_outlined,
        accent: colors.tertiary,
        value: _ValorError(
          failure: error is AppFailure ? error : const UnknownFailure(),
          onRetry: () => ref.invalidate(metasProvider),
        ),
      ),
      data: (List<MetaAhorro> lista) {
        final MetaAhorro? meta = goalId == null
            ? metaDestacada(lista, _hoy())
            : lista.where((MetaAhorro meta) => meta.id == goalId).firstOrNull;
        if (meta == null) {
          return _SummaryColumn(
            label: 'Meta de ahorro',
            icon: Icons.savings_outlined,
            accent: colors.tertiary,
            onTap: () => context.go(AppRoutes.metas),
            value: Text(
              goalId == null
                  ? 'Sin meta todavía'
                  : 'Meta no disponible. Edita este acceso.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        }
        final Decimal? objetivo = meta.montoObjetivo;
        return _SummaryColumn(
          label: 'Meta de ahorro',
          icon: Icons.savings_outlined,
          accent: colors.tertiary,
          onTap: () => context.go(AppRoutes.metas),
          value: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                meta.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              NeoMoneyText(
                amount: meta.montoActual,
                size: NeoMoneySize.body,
                maxLines: null,
                tone: NeoMoneyTone.savings,
              ),
              if (objetivo != null && objetivo > Decimal.zero) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                NeoProgress(
                  value: _progreso(meta.montoActual, objetivo),
                  color: colors.tertiary,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${_porcentaje(meta.montoActual, objetivo)} % · '
                  'de ${Money.formatClp(objetivo)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  static double _progreso(Decimal actual, Decimal objetivo) {
    final double valor = (actual / objetivo)
        .toDecimal(scaleOnInfinitePrecision: 6)
        .toDouble();
    return valor.clamp(0.0, 1.0);
  }

  static String _porcentaje(Decimal actual, Decimal objetivo) {
    final Decimal pct = (actual * Decimal.fromInt(100) / objetivo)
        .toDecimal(scaleOnInfinitePrecision: 6)
        .round(scale: 0);
    return pct.toString();
  }
}

class _TarjetaImporte extends ConsumerWidget {
  const _TarjetaImporte({required this.expenses});

  final bool expenses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final AsyncValue<PlanMensual> resumen = ref.watch(resumenMesProvider);

    final String label = expenses ? 'Gastos del mes' : 'Ingresos del mes';
    final IconData icon = expenses ? Icons.south_east : Icons.payments_outlined;
    final Color accent = expenses ? colors.danger : colors.success;

    return resumen.when(
      loading: () => _SummaryColumn(
        label: label,
        icon: icon,
        accent: accent,
        value: const _ValorCargando(),
      ),
      error: (Object error, StackTrace _) => _SummaryColumn(
        label: label,
        icon: icon,
        accent: accent,
        value: _ValorError(
          failure: error is AppFailure ? error : const UnknownFailure(),
          onRetry: () => ref.invalidate(resumenMesProvider),
        ),
      ),
      data: (PlanMensual plan) => _SummaryColumn(
        onTap: () => context.push<void>(AppRoutes.movimientos),
        label: label,
        icon: icon,
        accent: accent,
        value: NeoMoneyText(
          amount: expenses
              ? plan.calculo.resumen.gastoRealTotal
              : plan.calculo.resumen.ingresoReal,
          size: NeoMoneySize.body,
          maxLines: null,
          tone: expenses ? NeoMoneyTone.expense : NeoMoneyTone.income,
        ),
      ),
    );
  }
}

class _TarjetaDeuda extends ConsumerWidget {
  const _TarjetaDeuda({required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final AsyncValue<List<Deuda>> debts = ref.watch(deudasProvider);
    final Deuda? debt = debts.value
        ?.where((Deuda item) => item.id == id)
        .firstOrNull;
    return _SummaryColumn(
      label: debt?.nombre ?? 'Deuda',
      icon: Icons.account_balance_wallet_outlined,
      accent: colors.warning,
      onTap: debt == null
          ? null
          : () => context.push<void>(AppRoutes.deudaDetalle(id)),
      value: debts.when(
        loading: () => const _ValorCargando(),
        error: (Object error, _) => _ValorError(
          failure: error is AppFailure ? error : const UnknownFailure(),
          onRetry: () => ref.invalidate(deudasProvider),
        ),
        data: (_) => debt == null
            ? const Text('Deuda no disponible. Elige otro acceso.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Pendiente · ${Money.formatClp(debt.montoRestante)}'),
                  if (debt.proximaCuotaMontoPendiente case final Decimal cuota)
                    Text('Próxima cuota · ${Money.formatClp(cuota)}'),
                  if (debt.proximaFechaVencimiento case final fecha?)
                    Text('Vence · $fecha'),
                ],
              ),
      ),
    );
  }
}

class _TarjetaPlan extends ConsumerWidget {
  const _TarjetaPlan({required this.entry});

  final QuickAccess entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final AsyncValue<PlanMensual> state = ref.watch(resumenMesProvider);
    final PlanMensual? plan = state.value;
    final GrupoResultado? group = entry.type == QuickAccessType.planGroup
        ? plan?.grupos
              .where((GrupoResultado group) => group.id == entry.resourceId)
              .firstOrNull
        : null;
    final PartidaPlan? item =
        entry.type == QuickAccessType.planItem &&
            plan != null &&
            plan.mes == entry.month
        ? plan.partida(entry.resourceId!)
        : null;
    return _SummaryColumn(
      label:
          group?.nombre ??
          item?.nombre ??
          switch (entry.type) {
            QuickAccessType.planFree => 'Libre del plan',
            QuickAccessType.planMargin => 'Margen de seguridad',
            QuickAccessType.planBudget => 'Total planificado',
            QuickAccessType.planGroup => 'Grupo del plan',
            _ => 'Partida del plan',
          },
      icon: Icons.calendar_month_outlined,
      accent: colors.secondary,
      onTap: () => context.go(AppRoutes.plan),
      value: state.when(
        loading: () => const _ValorCargando(),
        error: (Object error, _) => _ValorError(
          failure: error is AppFailure ? error : const UnknownFailure(),
          onRetry: () => ref.invalidate(resumenMesProvider),
        ),
        data: (PlanMensual plan) {
          if (entry.type.needsResource) {
            final Decimal? used = group?.real ?? item?.real;
            final Decimal? planned =
                group?.planificado ?? item?.montoPlanificado;
            if (used == null || planned == null) {
              return const Text('No disponible este mes. Elige otro acceso.');
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Usado · ${Money.formatClp(used)}'),
                Text('Planificado · ${Money.formatClp(planned)}'),
                if (item != null) Text(estadoPlanLabel(item.estado)),
              ],
            );
          }

          if (!plan.existe) {
            return const Text('Sin planificación este mes');
          }
          final ResumenCalculado summary = plan.calculo.resumen;
          final String? value = switch (entry.type) {
            QuickAccessType.planFree =>
              summary.remanenteLibre == null
                  ? null
                  : Money.formatClp(summary.remanenteLibre!),
            QuickAccessType.planMargin =>
              summary.margenSeguridadPct == null
                  ? null
                  : '${summary.margenSeguridadPct} %',
            _ => Money.formatClp(summary.planificadoTotal),
          };
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(value ?? 'No disponible'),
              if (entry.type != QuickAccessType.planBudget)
                Text(
                  modoPlanLabel(plan.modo),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ValorCargando extends StatelessWidget {
  const _ValorCargando();

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return Row(
      children: <Widget>[
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: colors.ink),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Cargando…',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _ValorError extends StatelessWidget {
  const _ValorError({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          failureMessage(failure),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          onPressed: onRetry,
          child: const Text('Reintentar', textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.label,
    required this.icon,
    required this.accent,
    required this.value,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Widget value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: AppRadii.smAll,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Icon(icon, size: 18, color: colors.onAccentSurface),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          value,
        ],
      ),
    );
    if (onTap == null) {
      return content;
    }
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadii.mdAll,
      child: InkWell(
        borderRadius: AppRadii.mdAll,
        onTap: onTap,
        child: content,
      ),
    );
  }
}
