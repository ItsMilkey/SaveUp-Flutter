import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../auth/domain/auth_session.dart';
import '../../../auth/presentation/auth_controllers.dart';
import '../../../metas/domain/meta_ahorro.dart';
import '../../../metas/presentation/controllers/metas_controller.dart';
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
        _draft.any((item) => item.entry.goalId != null)
        ? ref.watch(metasProvider).value ?? const <MetaAhorro>[]
        : const <MetaAhorro>[];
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
                          _entryLabel(_draft[i].entry, goals),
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

class _QuickAccessCatalog extends ConsumerWidget {
  const _QuickAccessCatalog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<MetaAhorro>> goals = ref.watch(metasProvider);
    Widget option(QuickAccess entry, [String? title]) => ListTile(
      title: Text(title ?? _entryLabel(entry, const <MetaAhorro>[])),
      onTap: () => Navigator.of(context).pop(entry),
    );
    return _QuickAccessSheet(
      title: 'Elegir acceso',
      children: <Widget>[
        for (final QuickAccessType type in QuickAccessType.values)
          option((type: type, goalId: null)),
        ...goals.when(
          loading: () => <Widget>[const Text('Cargando metas…')],
          error: (_, _) => <Widget>[
            TextButton(
              onPressed: () => ref.invalidate(metasProvider),
              child: const Text('Reintentar metas'),
            ),
          ],
          data: (List<MetaAhorro> items) => <Widget>[
            for (final MetaAhorro goal in items)
              option((
                type: QuickAccessType.goal,
                goalId: goal.id,
              ), goal.nombre),
          ],
        ),
      ],
    );
  }
}

class _QuickAccessSheet extends StatelessWidget {
  const _QuickAccessSheet({required this.title, required this.children});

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

String _entryLabel(QuickAccess entry, List<MetaAhorro> goals) =>
    switch (entry.type) {
      QuickAccessType.monthly => 'Ingresos y gastos del mes',
      QuickAccessType.income => 'Ingresos del mes',
      QuickAccessType.expenses => 'Gastos del mes',
      QuickAccessType.goal =>
        entry.goalId == null
            ? 'Meta destacada automática'
            : goals
                      .where((MetaAhorro goal) => goal.id == entry.goalId)
                      .firstOrNull
                      ?.nombre ??
                  'Meta seleccionada',
    };
