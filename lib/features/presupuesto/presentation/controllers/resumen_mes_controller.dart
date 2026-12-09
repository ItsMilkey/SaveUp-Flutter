import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/time/business_month.dart';
import '../../../auth/presentation/auth_controllers.dart';
import '../../data/dio_plan_mensual_repository.dart';
import '../../domain/plan_mensual.dart';

/// Plan del mes de negocio en curso, en modo solo lectura.
///
/// Alimenta los agregados mensuales de Inicio («Ingresos del mes») sin tocar
/// `planMensualProvider`: ese estado pertenece al arrastre de montos del plan y
/// no debe compartirse con una vista de resumen.
final FutureProvider<PlanMensual> resumenMesProvider =
    FutureProvider.autoDispose<PlanMensual>((Ref ref) {
      ref.watch(authSessionProvider);
      final String mes = BusinessMonth.fromInstant(DateTime.now()).toString();
      return ref.watch(planMensualRepositoryProvider).obtener(mes);
    });
