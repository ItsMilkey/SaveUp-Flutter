import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../auth/domain/auth_session.dart';
import '../../../auth/presentation/auth_controllers.dart';
import '../../../deudas/domain/deuda.dart';
import '../../../deudas/presentation/deudas_controller.dart';
import '../../../metas/domain/meta_ahorro.dart';
import '../../../metas/presentation/controllers/metas_controller.dart';
import '../../../presupuesto/domain/plan_calculo.dart';
import '../../../presupuesto/domain/plan_mensual.dart';
import '../../../presupuesto/presentation/controllers/resumen_mes_controller.dart';
import '../../data/quick_access_preferences.dart';
import 'tarjetas_resumen.dart';

class HomeQuickAccess extends ConsumerWidget {
  const HomeQuickAccess({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AuthSession session = ref.watch(authSessionProvider);
    if (session is! SessionAuthenticated) {
      return const SizedBox.shrink();
    }
    final String account = session.user.rut;
    return ref
        .watch(quickAccessesProvider(account))
        .when(
          loading: () => const Text(
            'Cargando accesos rápidos…',
            textAlign: TextAlign.center,
          ),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(quickAccessesProvider(account)),
            child: const Text('Reintentar accesos rápidos'),
          ),
          data: (List<QuickAccess> entries) {
            void edit() => showModalBottomSheet<void>(
              context: context,
              useRootNavigator: true,
              isScrollControlled: true,
              isDismissible: false,
              enableDrag: false,
              useSafeArea: true,
              showDragHandle: true,
              builder: (_) =>
                  _QuickAccessEditor(account: account, entries: entries),
            );

            if (entries.isEmpty) {
              return Center(
                child: TextButton.icon(
                  onPressed: edit,
                  icon: const Icon(Icons.add),
                  label: const Text('Añadir acceso'),
                ),
              );
            }
            return Column(
              children: <Widget>[
                if (entries.length == 1)
                  Center(child: TarjetasResumen(entry: entries.single))
                else
                  _QuickAccessCarousel(
                    key: ObjectKey(entries),
                    entries: entries,
                  ),
                TextButton.icon(
                  onPressed: edit,
                  icon: const Icon(Icons.tune),
                  label: const Text('Editar accesos'),
                ),
              ],
            );
          },
        );
  }
}

class _QuickAccessCarousel extends StatefulWidget {
  const _QuickAccessCarousel({super.key, required this.entries});

  final List<QuickAccess> entries;

  @override
  State<_QuickAccessCarousel> createState() => _QuickAccessCarouselState();
}

class _QuickAccessCarouselState extends State<_QuickAccessCarousel> {
  final ScrollController _scroll = ScrollController();
  int _index = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int index, double width) {
    final double offset = (index * width).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(offset);
    } else {
      _scroll.animateTo(
        offset,
        duration: AppMotion.fast,
        curve: AppMotion.curve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        return Column(
          children: <Widget>[
            NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification notification) {
                if (notification.depth == 0 &&
                    notification is ScrollEndNotification) {
                  final int index = (notification.metrics.pixels / width)
                      .round()
                      .clamp(0, widget.entries.length - 1);
                  if (_index != index) {
                    setState(() => _index = index);
                  }
                }
                return false;
              },
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const PageScrollPhysics(),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final QuickAccess entry in widget.entries)
                      SizedBox(
                        width: width,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: TarjetasResumen(entry: entry),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                IconButton(
                  tooltip: 'Acceso anterior',
                  onPressed: _index == 0 ? null : () => _go(_index - 1, width),
                  icon: const Icon(Icons.chevron_left),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text('${_index + 1} de ${widget.entries.length}'),
                ),
                IconButton(
                  tooltip: 'Acceso siguiente',
                  onPressed: _index == widget.entries.length - 1
                      ? null
                      : () => _go(_index + 1, width),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _QuickAccessEditor extends ConsumerStatefulWidget {
  const _QuickAccessEditor({required this.account, required this.entries});

  final String account;
  final List<QuickAccess> entries;

  @override
  ConsumerState<_QuickAccessEditor> createState() => _QuickAccessEditorState();
}

class _QuickAccessEditorState extends ConsumerState<_QuickAccessEditor> {
  late final List<({Key key, QuickAccess entry})> _draft = [
    for (final QuickAccess entry in widget.entries)
      (key: UniqueKey(), entry: entry),
  ];
  bool _saving = false;
  bool _failed = false;

  Future<void> _pick([int? index]) async {
    final QuickAccess? entry = await showModalBottomSheet<QuickAccess>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _QuickAccessCatalog(),
    );
    if (!mounted || entry == null) {
      return;
    }
    setState(() {
      if (index == null) {
        _draft.add((key: UniqueKey(), entry: entry));
      } else {
        _draft[index] = (key: _draft[index].key, entry: entry);
      }
    });
  }

  void _move(int from, int to) {
    setState(() => _draft.insert(to, _draft.removeAt(from)));
  }

  Future<void> _save() async {
    final AuthSession session = ref.read(authSessionProvider);
    if (session is! SessionAuthenticated ||
        session.user.rut != widget.account) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await ref
          .read(quickAccessPreferencesProvider)
          .write(widget.account, _draft.map((item) => item.entry).toList());
    } on Exception {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) {
      ref.invalidate(quickAccessesProvider(widget.account));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<MetaAhorro> goals =
        _draft.any(
          (item) =>
              item.entry.type == QuickAccessType.goal &&
              item.entry.resourceId != null,
        )
        ? ref.watch(metasProvider).value ?? const <MetaAhorro>[]
        : const <MetaAhorro>[];
    final List<Deuda> debts =
        _draft.any((item) => item.entry.type == QuickAccessType.debt)
        ? ref.watch(deudasProvider).value ?? const <Deuda>[]
        : const <Deuda>[];
    final PlanMensual? plan =
        _draft.any(
          (item) =>
              item.entry.type == QuickAccessType.planGroup ||
              item.entry.type == QuickAccessType.planItem,
        )
        ? ref.watch(resumenMesProvider).value
        : null;
    return PopScope(
      canPop: !_saving,
      child: _QuickAccessSheet(
        title: 'Accesos rápidos',
        children: <Widget>[
          Text('${_draft.length} de $maxQuickAccesses accesos'),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: _move,
            children: <Widget>[
              for (int i = 0; i < _draft.length; i++)
                Padding(
                  key: _draft[i].key,
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: NeoSurface(
                    density: AppDensity.list,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          _entryLabel(
                            _draft[i].entry,
                            goals,
                            debts: debts,
                            plan: plan,
                          ),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Wrap(
                          children: <Widget>[
                            if (!_saving)
                              ReorderableDragStartListener(
                                index: i,
                                child: const SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                            IconButton(
                              tooltip: 'Subir acceso ${i + 1}',
                              onPressed: _saving || i == 0
                                  ? null
                                  : () => _move(i, i - 1),
                              icon: const Icon(Icons.arrow_upward),
                            ),
                            IconButton(
                              tooltip: 'Bajar acceso ${i + 1}',
                              onPressed: _saving || i == _draft.length - 1
                                  ? null
                                  : () => _move(i, i + 1),
                              icon: const Icon(Icons.arrow_downward),
                            ),
                            IconButton(
                              tooltip: 'Cambiar acceso ${i + 1}',
                              onPressed: _saving ? null : () => _pick(i),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Quitar acceso ${i + 1}',
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _draft.removeAt(i)),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (_draft.length < maxQuickAccesses)
            TextButton.icon(
              onPressed: _saving ? null : _pick,
              icon: const Icon(Icons.add),
              label: const Text('Añadir acceso'),
            ),
          if (_failed)
            const Text('No se pudieron guardar los accesos. Intenta de nuevo.'),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            children: <Widget>[
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              NeoButton(
                label: 'Guardar',
                onPressed: _saving ? null : _save,
                loading: _saving,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAccessCatalog extends ConsumerStatefulWidget {
  const _QuickAccessCatalog();

  @override
  ConsumerState<_QuickAccessCatalog> createState() =>
      _QuickAccessCatalogState();
}

enum _CatalogSection { debts, plan, groups, items }

class _QuickAccessCatalogState extends ConsumerState<_QuickAccessCatalog> {
  _CatalogSection? _section;

  void _show(_CatalogSection? section) => setState(() => _section = section);

  Widget _option(QuickAccess entry, [String? title]) => ListTile(
    title: Text(title ?? _entryLabel(entry, const <MetaAhorro>[])),
    onTap: () => Navigator.of(context).pop(entry),
  );

  Widget _sectionLink(String label, _CatalogSection section) => ListTile(
    title: Text(label),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => _show(section),
  );

  Widget _retry(String label, VoidCallback onPressed) =>
      TextButton(onPressed: onPressed, child: Text(label));

  @override
  Widget build(BuildContext context) {
    final String title = switch (_section) {
      null => 'Elegir acceso',
      _CatalogSection.debts => 'Elegir deuda',
      _CatalogSection.plan => 'Planificación',
      _CatalogSection.groups => 'Elegir grupo',
      _CatalogSection.items => 'Elegir partida',
    };
    return _QuickAccessSheet(
      key: ValueKey<_CatalogSection?>(_section),
      title: title,
      children: <Widget>[
        if (_section != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _show(
                _section == _CatalogSection.groups ||
                        _section == _CatalogSection.items
                    ? _CatalogSection.plan
                    : null,
              ),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver'),
            ),
          ),
        ...switch (_section) {
          null => _root(),
          _CatalogSection.debts => _debts(),
          _CatalogSection.plan => <Widget>[
            _option(quickAccess(QuickAccessType.planFree)),
            _option(quickAccess(QuickAccessType.planMargin)),
            _option(quickAccess(QuickAccessType.planBudget)),
            _sectionLink('Grupo del plan', _CatalogSection.groups),
            _sectionLink('Partida del plan', _CatalogSection.items),
          ],
          _CatalogSection.groups => _planEntries(groups: true),
          _CatalogSection.items => _planEntries(groups: false),
        },
      ],
    );
  }

  List<Widget> _root() {
    final AsyncValue<List<MetaAhorro>> goals = ref.watch(metasProvider);
    return <Widget>[
      for (final QuickAccessType type in const [
        QuickAccessType.monthly,
        QuickAccessType.income,
        QuickAccessType.expenses,
        QuickAccessType.goal,
      ])
        _option(quickAccess(type)),
      _sectionLink('Deudas', _CatalogSection.debts),
      _sectionLink('Planificación', _CatalogSection.plan),
      ...goals.when(
        loading: () => <Widget>[const Text('Cargando metas…')],
        error: (_, _) => <Widget>[
          _retry('Reintentar metas', () => ref.invalidate(metasProvider)),
        ],
        data: (List<MetaAhorro> items) => <Widget>[
          for (final MetaAhorro goal in items)
            _option(
              quickAccess(QuickAccessType.goal, resourceId: goal.id),
              goal.nombre,
            ),
        ],
      ),
    ];
  }

  List<Widget> _debts() => ref
      .watch(deudasProvider)
      .when(
        loading: () => <Widget>[const Text('Cargando deudas…')],
        error: (_, _) => <Widget>[
          _retry('Reintentar deudas', () => ref.invalidate(deudasProvider)),
        ],
        data: (List<Deuda> debts) => <Widget>[
          if (debts.isEmpty) const Text('No hay deudas para elegir.'),
          for (final Deuda debt in debts)
            _option(
              quickAccess(QuickAccessType.debt, resourceId: debt.id),
              debt.nombre,
            ),
        ],
      );

  List<Widget> _planEntries({required bool groups}) => ref
      .watch(resumenMesProvider)
      .when(
        loading: () => <Widget>[const Text('Cargando planificación…')],
        error: (_, _) => <Widget>[
          _retry(
            'Reintentar planificación',
            () => ref.invalidate(resumenMesProvider),
          ),
        ],
        data: (PlanMensual plan) {
          final List<Widget> options = groups
              ? <Widget>[
                  for (final GrupoResultado group in plan.grupos)
                    if (group.id != null)
                      _option(
                        quickAccess(
                          QuickAccessType.planGroup,
                          resourceId: group.id,
                        ),
                        group.nombre,
                      ),
                ]
              : <Widget>[
                  for (final PartidaPlan item in plan.partidas)
                    _option(
                      quickAccess(
                        QuickAccessType.planItem,
                        resourceId: item.id,
                        month: plan.mes,
                      ),
                      item.nombre,
                    ),
                ];
          return options.isNotEmpty
              ? options
              : <Widget>[
                  Text(
                    groups
                        ? 'No hay grupos para elegir este mes.'
                        : 'No hay partidas para elegir este mes.',
                  ),
                ];
        },
      );
}

class _QuickAccessSheet extends StatelessWidget {
  const _QuickAccessSheet({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}

String _entryLabel(
  QuickAccess entry,
  List<MetaAhorro> goals, {
  List<Deuda> debts = const <Deuda>[],
  PlanMensual? plan,
}) => switch (entry.type) {
  QuickAccessType.monthly => 'Ingresos y gastos del mes',
  QuickAccessType.income => 'Ingresos del mes',
  QuickAccessType.expenses => 'Gastos del mes',
  QuickAccessType.debt =>
    debts
            .where((Deuda debt) => debt.id == entry.resourceId)
            .firstOrNull
            ?.nombre ??
        'Deuda seleccionada',
  QuickAccessType.planFree => 'Libre del plan',
  QuickAccessType.planMargin => 'Margen de seguridad',
  QuickAccessType.planBudget => 'Total planificado',
  QuickAccessType.planGroup =>
    plan?.grupos
            .where((GrupoResultado group) => group.id == entry.resourceId)
            .firstOrNull
            ?.nombre ??
        'Grupo seleccionado',
  QuickAccessType.planItem =>
    (plan?.mes == entry.month && entry.resourceId != null
            ? plan?.partida(entry.resourceId!)?.nombre
            : null) ??
        'Partida seleccionada',
  QuickAccessType.goal =>
    entry.resourceId == null
        ? 'Meta destacada automática'
        : goals
                  .where((MetaAhorro goal) => goal.id == entry.resourceId)
                  .firstOrNull
                  ?.nombre ??
              'Meta seleccionada',
};
