import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../media.dart';
import '../error_ui.dart';
import '../store.dart';

/// Tout ce qui est fini, avec les deux notes.
class FinishedScreen extends StatefulWidget {
  const FinishedScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<FinishedScreen> createState() => _FinishedScreenState();
}

enum _Who { moi, elle, deux }

class _FinishedScreenState extends State<FinishedScreen> {
  AppStore get store => widget.store;

  _Who? _who; // null = tout afficher (aucun segment sélectionné)
  MediaKind? _kind; // null = tous les types
  bool _byNote = false; // false = tri par date
  bool _asc = false; // false = décroissant

  /// Moyenne des notes données (celle de l'un, de l'autre ou des deux). Null si aucune.
  double? _avg(MediaItem m) {
    final r = [store.myRating(m.id), store.partnerRating(m.id)].whereType<double>();
    if (r.isEmpty) return null;
    return r.reduce((a, b) => a + b) / r.length;
  }

  bool _keep(MediaItem m) {
    if (_kind != null && m.kind != _kind) return false;
    final mine = store.myFinish(m) != null;
    final her = store.partnerFinish(m) != null;
    return switch (_who) {
      null => true,
      _Who.moi => mine,
      _Who.elle => her,
      _Who.deux => mine && her,
    };
  }

  /// Date de tri : celle de la personne concernée, sinon la plus récente des deux.
  DateTime _date(MediaItem m) => switch (_who) {
        _Who.moi => store.myFinish(m) ?? store.lastFinish(m),
        _Who.elle => store.partnerFinish(m) ?? store.lastFinish(m),
        _ => store.lastFinish(m),
      };

  int _compare(MediaItem a, MediaItem b) {
    final byDate = _asc ? _date(a).compareTo(_date(b)) : _date(b).compareTo(_date(a));
    if (!_byNote) return byDate;
    final x = _avg(a), y = _avg(b);
    if (x == null && y == null) return _date(b).compareTo(_date(a));
    if (x == null) return 1; // sans note : toujours à la fin
    if (y == null) return -1;
    final c = _asc ? x.compareTo(y) : y.compareTo(x);
    return c != 0 ? c : _date(b).compareTo(_date(a));
  }

  Widget _menuButton(Widget icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          icon,
          const SizedBox(width: 8),
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_drop_down),
        ]),
      );

  Widget _controls() {
    final sortLabel = _byNote ? 'Note' : 'Date';
    PopupMenuItem<String> sortItem(String v, String text, bool on) =>
        PopupMenuItem<String>(
          value: v,
          child: Row(children: [
            Expanded(child: Text(text)),
            if (on) const Icon(Icons.check, size: 18),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Who>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              segments: [
                const ButtonSegment(value: _Who.moi, label: Text('Moi')),
                ButtonSegment(
                  value: _Who.elle,
                  label: Text(_partnerName,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const ButtonSegment(
                  value: _Who.deux,
                  label: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Ensemble'),
                    SizedBox(width: 3),
                    Icon(Icons.favorite, size: 13, color: Color(0xFFE0566F)),
                  ]),
                ),
              ],
              emptySelectionAllowed: true,
              selected: _who == null ? <_Who>{} : {_who!},
              onSelectionChanged: (s) =>
                  setState(() => _who = s.isEmpty ? null : s.first),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: PopupMenuButton<String>(
                position: PopupMenuPosition.under,
                onSelected: (v) => setState(() =>
                    _kind = v == '__all' ? null : MediaKind.values.byName(v)),
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    value: '__all',
                    child: Row(children: [
                      const Icon(Icons.category_outlined, size: 20),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('Tous les types')),
                      if (_kind == null) const Icon(Icons.check, size: 18),
                    ]),
                  ),
                  for (final k in MediaKind.values)
                    PopupMenuItem<String>(
                      value: k.name,
                      child: Row(children: [
                        Icon(k.icon, size: 20, color: k.color),
                        const SizedBox(width: 10),
                        Expanded(child: Text(k.plural)),
                        if (_kind == k) const Icon(Icons.check, size: 18),
                      ]),
                    ),
                ],
                child: _menuButton(
                  Icon(_kind?.icon ?? Icons.category_outlined,
                      size: 20, color: _kind?.color),
                  'Type : ${_kind?.plural ?? 'Tous'}',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PopupMenuButton<String>(
                position: PopupMenuPosition.under,
                onSelected: (v) => setState(() {
                  _byNote = v.startsWith('note');
                  _asc = v.endsWith('asc');
                }),
                itemBuilder: (_) => [
                  sortItem('date_desc', 'Date, récent d\'abord', !_byNote && !_asc),
                  sortItem('date_asc', 'Date, ancien d\'abord', !_byNote && _asc),
                  sortItem('note_desc', 'Note, meilleure d\'abord', _byNote && !_asc),
                  sortItem('note_asc', 'Note, moins bonne d\'abord', _byNote && _asc),
                ],
                child: _menuButton(
                  Icon(_asc ? Icons.arrow_upward : Icons.arrow_downward, size: 20),
                  'Tri : $sortLabel',
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  String get _partnerName =>
      (store.partner?.name.isNotEmpty ?? false) ? store.partner!.name : 'Elle';

  String _day(DateTime d) => DateFormat.yMMMd('fr_FR').format(d);

  /// Ligne d'une personne dans la liste : date de fin et note.
  Widget _personLine(String who, DateTime? date, double? value) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            SizedBox(width: 64, child: Text(who, overflow: TextOverflow.ellipsis)),
            if (date == null)
              const Text('pas fini', style: TextStyle(fontSize: 12))
            else ...[
              Text(_day(date), style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 8),
              Stars(value: value, size: 16),
              if (value != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(fmtRating(value), style: const TextStyle(fontSize: 12)),
                ),
              if (value == null)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Text('pas noté', style: TextStyle(fontSize: 12)),
                ),
            ],
          ],
        ),
      );

  void _err(BuildContext ctx, Object e) {
    if (ctx.mounted) {
      showError(ctx, e);
    }
  }

  Future<void> _pickMyDate(BuildContext ctx, MediaItem m) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: ctx,
      initialDate: store.myFinish(m) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day, 23, 59),
      helpText: 'Ma date de fin',
    );
    if (d == null) return;
    try {
      await store.setMyFinishDate(m, d);
    } catch (e) {
      _err(ctx, e);
    }
  }

  /// Aperçu rapide : seulement les deux commentaires, pas toute la fiche.
  Future<void> _showComments(BuildContext context, MediaItem m) async {
    final mine = store.myComment(m.id);
    final hers = store.partnerComment(m.id);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(m.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Moi', style: Theme.of(ctx).textTheme.labelLarge),
            const SizedBox(height: 2),
            Text(mine ?? 'Pas de commentaire'),
            const SizedBox(height: 16),
            Text(_partnerName, style: Theme.of(ctx).textTheme.labelLarge),
            const SizedBox(height: 2),
            Text(hers ?? 'Pas de commentaire'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, MediaItem m) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final cur = store.media.firstWhere((x) => x.id == m.id, orElse: () => m);
          return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title, style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 16),
                const Text('Moi'),
                const SizedBox(height: 4),
                if (store.myFinish(cur) == null && cur.status == 'current')
                  Text(store.statusLabel(cur))
                else if (store.myFinish(cur) == null)
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.event),
                    label: const Text('J\'ai aussi fini : choisir ma date'),
                    onPressed: () => _pickMyDate(ctx, cur),
                  )
                else ...[
                  TextButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text(
                        'Fini le ${_day(store.myFinish(cur)!)} (modifier)'),
                    onPressed: () => _pickMyDate(ctx, cur),
                  ),
                  Stars(
                    value: store.myRating(m.id),
                    size: 38,
                    onChanged: (v) async {
                      try {
                        await store.setRating(cur, v);
                      } catch (e) {
                        _err(ctx, e);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  _CommentField(
                    key: ValueKey('comment-${m.id}'),
                    initial: store.myComment(m.id) ?? '',
                    onSave: (t) => store.setComment(cur, t),
                    onError: (e) => _err(ctx, e),
                  ),
                ],
                const SizedBox(height: 16),
                Text(_partnerName),
                const SizedBox(height: 4),
                if (store.partnerFinish(cur) == null)
                  const Text('Pas encore fini')
                else ...[
                  Text('Fini le ${_day(store.partnerFinish(cur)!)}'),
                  const SizedBox(height: 4),
                  Stars(value: store.partnerRating(m.id), size: 24),
                  if (store.partnerComment(m.id) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.sticky_note_2_outlined, size: 18),
                          const SizedBox(width: 6),
                          Expanded(child: Text(store.partnerComment(m.id)!)),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                if (cur.status == 'done')
                TextButton.icon(
                  icon: const Icon(Icons.undo),
                  label: const Text('Remettre en cours'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await store.reopen(m);
                    } catch (e) {
                      if (context.mounted) {
                        showError(context, e);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // Fini pour au moins un des deux (un titre repris en cours par l'un reste chez l'autre).
        final done = store.media
            .where((m) =>
                m.status == 'done' ||
                (m.status == 'current' &&
                    (store.myFinish(m) != null || store.partnerFinish(m) != null)))
            .toList();
        if (done.isEmpty) {
          return const Center(child: Text('Rien de fini pour l\'instant.'));
        }
        final items = done.where(_keep).toList()..sort(_compare);
        if (items.isEmpty) {
          return Column(children: [
            _controls(),
            const Expanded(child: Center(child: Text('Aucun titre ici.'))),
          ]);
        }
        return Column(children: [
          _controls(),
          Expanded(
            child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final m in items)
              Card(
                key: ValueKey('done-${m.id}'),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _open(context, m),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                          left: BorderSide(color: m.kind.color, width: 4)),
                    ),
                    child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Cover(url: m.coverUrl, kind: m.kind, height: 80),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(m.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                ),
                                if (store.myComment(m.id) != null ||
                                    store.partnerComment(m.id) != null)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () => _showComments(context, m),
                                    child: const Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Icon(Icons.sticky_note_2_outlined,
                                          size: 20),
                                    ),
                                  ),
                              ]),
                              const SizedBox(height: 2),
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: m.kind.color.withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(m.kind.icon,
                                              size: 13, color: m.kind.color),
                                          const SizedBox(width: 4),
                                          Text(m.kind.label,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall),
                                        ]),
                                  ),
                                  if (_avg(m) != null)
                                    Row(mainAxisSize: MainAxisSize.min, children: [
                                      Icon(Icons.star,
                                          size: 14, color: Colors.amber.shade700),
                                      const SizedBox(width: 2),
                                      Text(fmtRating(_avg(m)!),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall),
                                    ]),
                                ],
                              ),
                              const SizedBox(height: 6),
                              _personLine('Moi', store.myFinish(m),
                                  store.myRating(m.id)),
                              _personLine(_partnerName, store.partnerFinish(m),
                                  store.partnerRating(m.id)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
              ),
          ],
        ),
          ),
        ]);
      },
    );
  }
}

/// Champ du commentaire court : enregistré quand on quitte le champ ou la fiche.
class _CommentField extends StatefulWidget {
  const _CommentField({
    super.key,
    required this.initial,
    required this.onSave,
    required this.onError,
  });
  final String initial;
  final Future<void> Function(String) onSave;
  final void Function(Object) onError;

  @override
  State<_CommentField> createState() => _CommentFieldState();
}

class _CommentFieldState extends State<_CommentField> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);
  final FocusNode _focus = FocusNode();
  late String _saved = widget.initial;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
  }

  Future<void> _save({bool quiet = false}) async {
    final t = _c.text.trim();
    if (t == _saved) return;
    _saved = t;
    try {
      await widget.onSave(t);
    } catch (e) {
      if (!quiet) widget.onError(e);
    }
  }

  @override
  void dispose() {
    _save(quiet: true);
    _focus.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _c,
      focusNode: _focus,
      maxLength: 80,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _save(),
      decoration: const InputDecoration(
        labelText: 'Mon commentaire (facultatif)',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.sticky_note_2_outlined),
      ),
    );
  }
}
