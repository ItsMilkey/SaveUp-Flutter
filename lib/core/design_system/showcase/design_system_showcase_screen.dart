import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../design_system.dart';

/// Galería interna (solo debug) para revisar tokens y átomos.
///
/// No controla la apariencia de la app: renderiza con el tema activo. El único
/// dueño de la preferencia es `Más → Tema` (`features/appearance`), para que no
/// existan dos interruptores de tema que se comporten distinto.
class DesignSystemShowcaseScreen extends StatefulWidget {
  const DesignSystemShowcaseScreen({super.key});

  @override
  State<DesignSystemShowcaseScreen> createState() =>
      _DesignSystemShowcaseScreenState();
}

class _DesignSystemShowcaseScreenState
    extends State<DesignSystemShowcaseScreen> {
  String _segment = 'Semana';
  DateTime _periodo = DateTime(2026, 11);
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Builder(
        builder: (BuildContext context) {
          final ThemeData theme = Theme.of(context);
          final SaveUpColors colors = theme.extension<SaveUpColors>()!;
          return Scaffold(
            appBar: AppBar(title: const Text('Design System')),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                Text(
                  'SaveUp Design System',
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Neo-brutalismo modular: tokens → theme → átomos.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
                _section(
                  context,
                  'Tema activo',
                  Text(
                    'Esta pantalla usa el tema de la app. Para cambiarlo, '
                    'usa Más → Tema.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                _section(
                  context,
                  'Paleta',
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      _Swatch('Tinta', colors.ink),
                      _Swatch('Papel', colors.surface),
                      _Swatch('Fondo', colors.canvas),
                      _Swatch('Primario', colors.primary),
                      _Swatch('Secundario', colors.secondary),
                      _Swatch('Terciario', colors.tertiary),
                      _Swatch('Acento', colors.accent),
                      _Swatch('Éxito', colors.success),
                      _Swatch('Aviso', colors.warning),
                      _Swatch('Error', colors.danger),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Tipografía',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Display Archivo Black',
                        style: theme.textTheme.displaySmall,
                      ),
                      Text(
                        'Headline Space Grotesk',
                        style: theme.textTheme.headlineMedium,
                      ),
                      Text('Title', style: theme.textTheme.titleLarge),
                      Text(
                        'Body: texto de apoyo para explicar una acción.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        'LABEL / METADATA',
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Etiquetas y cifras (R-4)',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'SALDO DISPONIBLE · NECESIDADES · AHORRO',
                        style: AppTypography.label(
                          size: 12,
                          color: colors.muted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '1.234.567  ·  98.765  ·  4.321',
                        style: AppTypography.text(
                          size: 22,
                          weight: FontWeight.w700,
                          numeric: true,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Cifras tabulares: el ancho no cambia al actualizar el monto.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Escala de elevación (R-2)',
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      for (final AppDensity density in AppDensity.values)
                        SizedBox(
                          width: 150,
                          child: NeoSurface(
                            density: density,
                            child: Text(
                              density.name.toUpperCase(),
                              style: AppTypography.label(
                                size: 11,
                                color: colors.muted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Botones',
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      NeoButton(
                        label: 'Primario',
                        icon: Icons.add,
                        onPressed: () {},
                      ),
                      NeoButton(
                        label: 'Secundario',
                        variant: NeoButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      NeoButton(
                        label: 'Ghost',
                        variant: NeoButtonVariant.ghost,
                        onPressed: () {},
                      ),
                      NeoButton(
                        label: 'Eliminar',
                        variant: NeoButtonVariant.danger,
                        onPressed: () {},
                      ),
                      const NeoButton(label: 'Deshabilitado', onPressed: null),
                      const NeoButton(
                        label: 'Cargando',
                        loading: true,
                        onPressed: null,
                      ),
                      const NeoButton(
                        label: 'Ancho',
                        expanded: true,
                        onPressed: _noop,
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Icon buttons',
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      NeoIconButton(
                        icon: Icons.add,
                        tooltip: 'Agregar',
                        onPressed: () {},
                      ),
                      NeoIconButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Editar',
                        variant: NeoIconButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      NeoIconButton(
                        icon: Icons.more_horiz,
                        tooltip: 'Más',
                        variant: NeoIconButtonVariant.ghost,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Inputs',
                  Column(
                    children: <Widget>[
                      const NeoInput(
                        label: 'Nombre',
                        hint: 'Ej. Viaje a Japón',
                        prefixIcon: Icons.label_outline,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const NeoInput(
                        label: 'Monto',
                        hint: r'$ 0',
                        helper: 'Máximo 13 enteros y 2 decimales.',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const NeoInput(
                        label: 'Con error',
                        error: 'Ingresa un monto válido.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const NeoInput(label: 'Deshabilitado', enabled: false),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Badges y progreso',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: const <Widget>[
                          NeoBadge(label: 'Necesidad'),
                          NeoBadge(label: 'Deseo', color: AppColors.magenta),
                          NeoBadge(
                            label: 'Cerca del plan',
                            color: AppColors.cyan,
                            icon: Icons.trending_up,
                          ),
                          NeoBadge(
                            label: 'Sobre el plan',
                            color: AppColors.danger,
                            icon: Icons.warning_amber,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const NeoProgress(value: 0.72, label: 'Ahorro · 72 %'),
                      const SizedBox(height: AppSpacing.md),
                      const NeoProgress(
                        value: 1,
                        color: AppColors.green,
                        label: 'Meta cumplida',
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Progreso semántico',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const <Widget>[
                      NeoProgress(
                        value: 0.62,
                        tone: NeoProgressTone.bajo,
                        label: 'Bajo el plan',
                        trailingLabel: '62 % gastado',
                      ),
                      SizedBox(height: AppSpacing.md),
                      NeoProgress(
                        value: 0.91,
                        tone: NeoProgressTone.cerca,
                        label: 'Cerca del plan',
                        trailingLabel: '91 % gastado',
                      ),
                      SizedBox(height: AppSpacing.md),
                      NeoProgress(
                        value: 1.12,
                        tone: NeoProgressTone.sobre,
                        label: 'Sobre el plan',
                        trailingLabel: '112 % gastado',
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Tarjetas de resumen',
                  Column(
                    children: <Widget>[
                      NeoStatCard(
                        label: 'Meta de ahorro',
                        icon: Icons.savings_outlined,
                        accent: AppColors.green,
                        value: Text(
                          'Viaje a Japón',
                          style: theme.textTheme.titleMedium,
                        ),
                        progress: const NeoProgress(
                          value: 0.72,
                          tone: NeoProgressTone.cerca,
                          trailingLabel: '72 %',
                        ),
                        onTap: () {},
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeoStatCard(
                        label: 'Ingresos del mes',
                        icon: Icons.trending_up,
                        accent: AppColors.cyan,
                        value: NeoMoneyText(
                          amount: Decimal.fromInt(1234567),
                          size: NeoMoneySize.headline,
                          tone: NeoMoneyTone.income,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeoStatCard(
                        label: 'Sin datos',
                        icon: Icons.insights_outlined,
                        accent: AppColors.lavender,
                        value: Text('—', style: theme.textTheme.titleMedium),
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Filtros',
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      NeoFilterChip(
                        label: 'Categoría',
                        icon: Icons.category_outlined,
                        onTap: () {},
                      ),
                      NeoFilterChip(
                        label: 'Este mes',
                        icon: Icons.calendar_today_outlined,
                        selected: true,
                        onTap: () {},
                      ),
                      NeoFilterChip(
                        label: 'Comida',
                        selected: true,
                        onTap: () {},
                        onRemove: () {},
                      ),
                      const NeoFilterChip(label: 'Sin acción'),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Campana',
                  Row(
                    children: <Widget>[
                      NeoNotificationButton(onPressed: () {}),
                      const SizedBox(width: AppSpacing.md),
                      NeoNotificationButton(onPressed: () {}, count: 3),
                      const SizedBox(width: AppSpacing.md),
                      NeoNotificationButton(onPressed: () {}, count: 128),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Segmentado',
                  NeoSegmented<String>(
                    values: const <String>['Día', 'Semana', 'Mes'],
                    labels: const <String>['Día', 'Semana', 'Mes'],
                    selected: _segment,
                    onChanged: (String value) =>
                        setState(() => _segment = value),
                  ),
                ),
                _section(
                  context,
                  'Tarjetas y densidad',
                  Column(
                    children: <Widget>[
                      NeoCard(
                        density: AppDensity.hero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Hero / saldo',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              r'$1.234.567',
                              style: theme.textTheme.displaySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeoCard(
                        child: const Text(
                          'Section / formulario o tarjeta de detalle.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeoCard(
                        density: AppDensity.list,
                        child: const Text('List / movimiento o deuda.'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeoCard(
                        density: AppDensity.table,
                        child: const Text(
                          'Table / leyenda de gráfico o fila densa.',
                        ),
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Dinero y stat',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      NeoMoneyText(
                        amount: Decimal.fromInt(1234567),
                        size: NeoMoneySize.display,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          NeoMoneyText(
                            amount: Decimal.fromInt(25000),
                            tone: NeoMoneyTone.income,
                            signed: true,
                          ),
                          NeoMoneyText(
                            amount: Decimal.fromInt(-25000),
                            tone: NeoMoneyTone.expense,
                          ),
                          NeoMoneyText(
                            amount: Decimal.fromInt(120000),
                            tone: NeoMoneyTone.savings,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: NeoStat(
                              label: 'Ingresos',
                              icon: Icons.trending_up,
                              value: NeoMoneyText(
                                amount: Decimal.fromInt(1234567),
                                size: NeoMoneySize.headline,
                                tone: NeoMoneyTone.income,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: NeoStat(
                              label: 'Gastos',
                              icon: Icons.trending_down,
                              value: NeoMoneyText(
                                amount: Decimal.fromInt(456789),
                                size: NeoMoneySize.headline,
                                tone: NeoMoneyTone.expense,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'List item y encabezado',
                  Column(
                    children: <Widget>[
                      const NeoSectionHeader(
                        title: 'Movimientos',
                        subtitle: 'Últimos del mes',
                        action: Text('Ver todo'),
                      ),
                      NeoListItem(
                        leading: const Icon(Icons.shopping_bag_outlined),
                        title: 'Supermercado',
                        subtitle: 'Alimentación · Hoy',
                        trailing: NeoMoneyText(
                          amount: Decimal.fromInt(-25000),
                          tone: NeoMoneyTone.expense,
                        ),
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Estados',
                  Column(
                    children: <Widget>[
                      const NeoErrorBand(
                        message: 'Datos inválidos: revisa los campos.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const NeoErrorState(
                        message: 'No se pudieron cargar los datos.',
                        onRetry: _noop,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const NeoLoading(rows: 2),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Patrones',
                  Column(
                    children: <Widget>[
                      NeoMonthPicker(
                        label: _mesLabel(_periodo),
                        onPrevious: () => _moverMes(-1),
                        onNext: () => _moverMes(1),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeoChartCard(
                        title: 'Gastos por mes',
                        subtitle: 'Últimos 6 meses',
                        legend: const Wrap(
                          spacing: 8,
                          children: <Widget>[
                            NeoBadge(label: 'Gastos', color: AppColors.orange),
                            NeoBadge(label: 'Ahorro', color: AppColors.green),
                          ],
                        ),
                        child: SizedBox(
                          height: 120,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              for (int i = 0; i < 6; i++)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Container(
                                      height: 40.0 + (i * 12),
                                      decoration: BoxDecoration(
                                        color: i.isEven
                                            ? AppColors.orange
                                            : AppColors.green,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(AppRadii.sm),
                                            ),
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .extension<SaveUpColors>()!
                                              .border,
                                          width: AppBorders.regular,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _section(
                  context,
                  'Navegación',
                  NeoBottomNav(
                    destinations: const <NeoBottomDestination>[
                      NeoBottomDestination(
                        label: 'Inicio',
                        icon: Icons.home_outlined,
                        selectedIcon: Icons.home,
                      ),
                      NeoBottomDestination(
                        label: 'Deudas',
                        icon: Icons.account_balance_wallet_outlined,
                        selectedIcon: Icons.account_balance_wallet,
                      ),
                      NeoBottomDestination(
                        label: 'Plan',
                        icon: Icons.calendar_month_outlined,
                        selectedIcon: Icons.calendar_month,
                      ),
                      NeoBottomDestination(
                        label: 'Presupuesto',
                        icon: Icons.pie_chart_outline,
                        selectedIcon: Icons.pie_chart,
                      ),
                      NeoBottomDestination(
                        label: 'Más',
                        icon: Icons.grid_view_outlined,
                        selectedIcon: Icons.grid_view,
                        dragSelectable: false,
                      ),
                    ],
                    selectedIndex: _navIndex,
                    onSelected: (int index) {
                      if (index == 4) {
                        NeoMoreMenu.show(
                          context,
                          options: <NeoMoreOption>[
                            NeoMoreOption(
                              label: 'Metas',
                              icon: Icons.savings_outlined,
                              onTap: () {},
                            ),
                            NeoMoreOption(
                              label: 'Analítica',
                              icon: Icons.insights_outlined,
                              onTap: () {},
                            ),
                            NeoMoreOption(
                              label: 'Reportes',
                              icon: Icons.file_download_outlined,
                              onTap: () {},
                            ),
                          ],
                        );
                        return;
                      }
                      setState(() => _navIndex = index);
                    },
                  ),
                ),
                _section(
                  context,
                  'Menú lateral',
                  NeoButton(
                    label: 'Abrir menú',
                    icon: Icons.menu,
                    variant: NeoButtonVariant.secondary,
                    onPressed: () => NeoMenuPanel.show(
                      context,
                      name: 'Ana Pérez',
                      email: 'ana@saveup.cl',
                      options: <NeoMenuOption>[
                        NeoMenuOption(
                          label: 'Colaboraciones',
                          icon: Icons.people_alt_outlined,
                          onTap: () {},
                        ),
                        NeoMenuOption(
                          label: 'Analítica',
                          icon: Icons.insights_outlined,
                          onTap: () {},
                        ),
                        NeoMenuOption(
                          label: 'Reportes',
                          icon: Icons.file_download_outlined,
                          badge: const NeoBadge(label: 'Pronto'),
                          onTap: () {},
                        ),
                      ],
                      settings: <NeoMenuOption>[
                        NeoMenuOption(
                          label: 'Tema',
                          icon: Icons.palette_outlined,
                          onTap: () {},
                        ),
                        NeoMenuOption(
                          label: 'Cambiar contraseña',
                          icon: Icons.lock_outline,
                          onTap: () {},
                        ),
                        NeoMenuOption(
                          label: 'Términos y privacidad',
                          icon: Icons.description_outlined,
                          onTap: () {},
                        ),
                      ],
                      destructive: <NeoMenuOption>[
                        NeoMenuOption(
                          label: 'Eliminar cuenta',
                          icon: Icons.person_remove_outlined,
                          onTap: () {},
                        ),
                        NeoMenuOption(
                          label: 'Cerrar sesión',
                          icon: Icons.logout,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                ),
                _section(
                  context,
                  'Diálogos y snackbar',
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      NeoButton(
                        label: 'Abrir diálogo',
                        variant: NeoButtonVariant.secondary,
                        onPressed: () => NeoDialog.show<void>(
                          context,
                          title: 'Título del diálogo',
                          child: const Text('Contenido de ejemplo.'),
                          actions: <Widget>[
                            NeoButton(
                              label: 'Cerrar',
                              variant: NeoButtonVariant.secondary,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      NeoButton(
                        label: 'Confirmar',
                        onPressed: () => _confirmar(context),
                      ),
                      NeoButton(
                        label: 'Snack success',
                        variant: NeoButtonVariant.secondary,
                        onPressed: () => NeoSnackbar.show(
                          context,
                          'Guardado correctamente.',
                          tone: NeoSnackbarTone.success,
                        ),
                      ),
                      NeoButton(
                        label: 'Snack error',
                        variant: NeoButtonVariant.secondary,
                        onPressed: () => NeoSnackbar.show(
                          context,
                          'No se pudo guardar.',
                          tone: NeoSnackbarTone.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
    );
  }

  String _mesLabel(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  void _moverMes(int delta) {
    setState(() {
      _periodo = DateTime(_periodo.year, _periodo.month + delta);
    });
  }

  Future<void> _confirmar(BuildContext context) async {
    final bool? confirmado = await NeoConfirmDialog.show(
      context,
      title: '¿Eliminar meta?',
      message: 'Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (!mounted || !context.mounted) {
      return;
    }
    NeoSnackbar.show(
      context,
      confirmado == true ? 'Confirmado.' : 'Cancelado.',
      tone: confirmado == true
          ? NeoSnackbarTone.success
          : NeoSnackbarTone.neutral,
    );
  }

  Widget _section(BuildContext context, String title, Widget child) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Container(
          width: 72,
          height: 56,
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadii.smAll,
            border: Border.all(
              color: theme.extension<SaveUpColors>()!.border,
              width: AppBorders.regular,
            ),
            boxShadow: theme.extension<SaveUpShadows>()!.forLevel(
              AppShadowLevel.sm,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}

void _noop() {}
