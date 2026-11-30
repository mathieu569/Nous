import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../category_style.dart';
import '../error_ui.dart';
import '../store.dart';
import '../utils.dart';
import 'categories_screen.dart';
import 'category_dialog.dart';
import 'event_edit_screen.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  AppStore get store => widget.store;

  /// null = tous, '' = sans catégorie, sinon id de catégorie.
  String? _filter;

  /// L'événement passe-t-il le filtre de catégorie actuel ?
  bool _matches(CoupleEvent e) {
    if (_filter == null) return true;
    if (_filter == '') return e.categoryId == null;
    return e.categoryId == _filter;
  }

  void _snack(Object e) {
    if (!mounted) return;
    showError(context, e);
  }

  Future<void> _addCategory() async {
    final d = await askCategory(context,
        defaultColor: store.categories.length % kCategoryColors.length);
    if (d == null || d.delete) return;
    try {
      final id = await store.addCategory(d.name, color: d.color, icon: d.icon);
      setState(() => _filter = id);
    } catch (e) {
      _snack(e);
    }
  }

  int _count(String? filter) => store.events.where((e) {
        if (filter == null) return true;
        if (filter == '') return e.categoryId == null;
        return e.categoryId == filter;
      }).length;

  /// Un seul bouton : la catégorie affichée, avec un menu pour changer.
  Widget _filterMenu() {
    final cur = _filter == null || _filter == '' ? null : store.categoryOf(_filter);
    final label = _filter == null
        ? 'Tous'
        : (_filter == '' ? 'Sans catégorie' : (cur?.name ?? 'Tous'));
    final scheme = Theme.of(context).colorScheme;
    PopupMenuItem<String> item(String value, Widget icon, String text, int? n,
            {bool selected = false}) =>
        PopupMenuItem<String>(
          value: value,
          child: Row(children: [
            icon,
            const SizedBox(width: 12),
            Expanded(child: Text(text, overflow: TextOverflow.ellipsis)),
            if (n != null)
              Text('$n', style: Theme.of(context).textTheme.bodySmall),
            if (selected)
              const Padding(
                  padding: EdgeInsets.only(left: 8), child: Icon(Icons.check, size: 18)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: PopupMenuButton<String>(
        position: PopupMenuPosition.under,
        constraints: const BoxConstraints(minWidth: 260),
        onSelected: (v) {
          if (v == '__new') {
            _addCategory();
          } else if (v == '__manage') {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => CategoriesScreen(store: store)));
          } else if (v == '__all') {
            setState(() => _filter = null);
          } else if (v == '__none') {
            setState(() => _filter = '');
          } else {
            setState(() => _filter = v);
          }
        },
        itemBuilder: (_) => [
          item('__all', const Icon(Icons.folder_open_outlined, size: 20), 'Tous',
              _count(null),
              selected: _filter == null),
          for (final c in store.categories)
            item(c.id, Icon(categoryIcon(c.icon), size: 20, color: categoryColor(c.color)),
                c.name, _count(c.id),
                selected: _filter == c.id),
          if (store.categories.isNotEmpty)
            item('__none', const Icon(Icons.label_off_outlined, size: 20),
                'Sans catégorie', _count(''),
                selected: _filter == ''),
          const PopupMenuDivider(),
          item('__new', Icon(Icons.add, size: 20, color: scheme.primary),
              'Nouvelle catégorie', null),
          item('__manage', const Icon(Icons.settings_outlined, size: 20),
              'Gérer les catégories', null),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(
              cur != null ? categoryIcon(cur.icon) : Icons.folder_open_outlined,
              size: 20,
              color: cur != null ? categoryColor(cur.color) : null,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text('Catégorie : $label', overflow: TextOverflow.ellipsis)),
            const Icon(Icons.arrow_drop_down),
          ]),
        ),
      ),
    );
  }

  void _open(BuildContext context, CoupleEvent? e) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventEditScreen(store: store, event: e),
      ),
    );
  }

  String _countdown(DateTime next, DateTime now) {
    final n = daysBetween(now, next);
    if (n <= 0) return 'Aujourd\'hui';
    if (n == 1) return 'Demain';
    return 'J-$n';
  }

  String _ago(DateTime at, DateTime now) {
    final n = daysBetween(at, now);
    if (n <= 0) return 'Aujourd\'hui';
    if (n == 1) return 'Hier';
    return 'Il y a $n j';
  }

  Widget _header(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold)),
    );
  }

  Widget _card(BuildContext context, CoupleEvent e, DateTime shown, DateTime now,
      bool isPast) {
    final cat = store.categoryOf(e.categoryId);
    final photo = store.image(e.photoPath);
    final hasNote = e.note != null && e.note!.isNotEmpty;
    final rep = repeatLabel(e.repeat);
    Widget? leading;
    if (photo != null) {
      leading = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(photo,
            width: 52, height: 52, fit: BoxFit.cover, gaplessPlayback: true),
      );
    } else if (store.imageFailed(e.photoPath)) {
      leading = SizedBox(
        width: 52,
        height: 52,
        child: ImageUnavailable(onRetry: () => store.retryImage(e.photoPath!)),
      );
    } else if (e.photoPath != null) {
      leading = const SizedBox(
        width: 52,
        height: 52,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final stripe = cat == null ? Colors.transparent : categoryColor(cat.color);
    return Card(
      key: ValueKey('${e.id}-${shown.millisecondsSinceEpoch}-$isPast'),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: stripe),
            Expanded(
              child: InkWell(
                onTap: () => _open(context, e),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (leading != null) ...[leading, const SizedBox(width: 12)],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.title,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${DateFormat.yMMMMd('fr_FR').format(shown)} à '
                              '${DateFormat.Hm('fr_FR').format(shown)}'
                              '${rep.isEmpty ? '' : ' · $rep'}',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                            if (cat != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: categoryColor(cat.color).withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(categoryIcon(cat.icon),
                                        size: 13, color: categoryColor(cat.color)),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(cat.name,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              Theme.of(context).textTheme.labelSmall),
                                    ),
                                  ]),
                                ),
                              ),
                            if (hasNote)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(e.note!,
                                    maxLines: 3, overflow: TextOverflow.ellipsis),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isPast ? _ago(shown, now) : _countdown(shown, now),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _open(context, null),
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final now = DateTime.now();
          if (_filter != null &&
              _filter != '' &&
              !store.categories.any((c) => c.id == _filter)) {
            _filter = null;
          }
          final upcoming = <(CoupleEvent, DateTime)>[];
          final past = <(CoupleEvent, DateTime)>[];
          for (final e in store.events.where(_matches)) {
            if (e.repeat == EventRepeat.none) {
              (e.at.isBefore(now) ? past : upcoming).add((e, e.at));
            } else {
              upcoming.add((e, nextOccurrence(e.at, e.repeat, now)));
              for (final o in pastOccurrences(e.at, e.repeat, now)) {
                past.add((e, o));
              }
            }
          }
          upcoming.sort((a, b) => a.$2.compareTo(b.$2));
          past.sort((a, b) => b.$2.compareTo(a.$2));

          if (store.events.isEmpty) {
            return Column(children: [
              _filterMenu(),
              const Expanded(
                  child: Center(child: Text('Aucun événement. Ajoutez-en un.'))),
            ]);
          }
          return Column(
            children: [
              _filterMenu(),
              Expanded(
                child: (upcoming.isEmpty && past.isEmpty)
                    ? const Center(child: Text('Aucun événement ici.'))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        children: [
                          if (upcoming.isNotEmpty) _header(context, 'À venir'),
                          for (final x in upcoming)
                            _card(context, x.$1, x.$2, now, false),
                          if (past.isNotEmpty) _header(context, 'Passés'),
                          for (final x in past)
                            _card(context, x.$1, x.$2, now, true),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
