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
import '../../../metas/domain/meta_ahorro.dart';
import '../../../metas/presentation/controllers/metas_controller.dart';
import '../../../presupuesto/domain/plan_mensual.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';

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

/// Tarjeta de resumen de Inicio: meta de ahorro destacada e ingresos del mes.
///
/// Cada columna resuelve su propio estado (cargando / error con reintento /
/// vacío) para que una petición caída no tumbe a la otra.
class TarjetasResumen extends StatelessWidget {
  const TarjetasResumen({super.key});

  @override
  Widget build(BuildContext context) {
    return const NeoSurface(
      padding: EdgeInsets.zero,
      density: AppDensity.list,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: _TarjetaMeta()),
            VerticalDivider(
              width: AppBorders.thin,
              thickness: AppBorders.thin,
              indent: AppSpacing.sm,
              endIndent: AppSpacing.sm,
            ),
            Expanded(child: _TarjetaIngresos()),
          ],
        ),
      ),
    );
  }
}

class _TarjetaMeta extends ConsumerWidget {
  const _TarjetaMeta();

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
        final MetaAhorro? meta = metaDestacada(lista, _hoy());
        if (meta == null) {
          return _SummaryColumn(
            label: 'Meta de ahorro',
            icon: Icons.savings_outlined,
            accent: colors.tertiary,
            onTap: () => context.go(AppRoutes.metas),
            value: Text(
              'Sin meta todavía',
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

class _TarjetaIngresos extends ConsumerWidget {
  const _TarjetaIngresos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final AsyncValue<PlanMensual> resumen = ref.watch(resumenMesProvider);

    return resumen.when(
      loading: () => _SummaryColumn(
        label: 'Ingresos del mes',
        icon: Icons.payments_outlined,
        accent: colors.success,
        value: const _ValorCargando(),
      ),
      error: (Object error, StackTrace _) => _SummaryColumn(
        label: 'Ingresos del mes',
        icon: Icons.payments_outlined,
        accent: colors.success,
        value: _ValorError(
          failure: error is AppFailure ? error : const UnknownFailure(),
          onRetry: () => ref.invalidate(resumenMesProvider),
        ),
      ),
      data: (PlanMensual plan) => _SummaryColumn(
        label: 'Ingresos del mes',
        icon: Icons.payments_outlined,
        accent: colors.success,
        value: NeoMoneyText(
          amount: plan.calculo.resumen.ingresoReal,
          size: NeoMoneySize.body,
          maxLines: null,
          tone: NeoMoneyTone.income,
        ),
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
          child: Text('Cargando…', style: Theme.of(context).textTheme.bodySmall),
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
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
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
