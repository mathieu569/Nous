import 'dart:async';

import 'package:flutter/material.dart';

import '../media.dart';
import '../media_api.dart';
import '../error_ui.dart';
import '../store.dart';

/// Recherche d'un film, d'une série ou d'un livre pour l'ajouter à ses envies.
class MediaSearchScreen extends StatefulWidget {
  const MediaSearchScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<MediaSearchScreen> createState() => _MediaSearchScreenState();
}

class _MediaSearchScreenState extends State<MediaSearchScreen> {
  final _q = TextEditingController();
  MediaKind _kind = MediaKind.film;
  List<MediaHit> _hits = [];
  bool _busy = false;
  bool _searched = false;
  String? _error;
  Timer? _typing;
  String _lastKey = '';

  @override
  void dispose() {
    _typing?.cancel();
    _q.dispose();
    super.dispose();
  }

  /// Filet de sécurité : si la touche du clavier ne lance rien (iPhone), la recherche
  /// part toute seule 1 s après la dernière lettre.
  void _onTyped(String text) {
    _typing?.cancel();
    if (text.trim().length < 3) return;
    _typing = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) _search(auto: true);
    });
  }

  Future<void> _search({bool auto = false}) async {
    final q = _q.text.trim();
    if (q.isEmpty) return;
    _typing?.cancel();
    if (_busy) return;
    final key = '${_kind.name}|$q';
    if (auto && key == _lastKey) return;
    _lastKey = key;
    if (!auto) FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await searchMedia(_kind, _q.text);
      if (!mounted) return;
      setState(() {
        _hits = r;
        _searched = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = mediaError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add(MediaHit h) async {
    try {
      await widget.store.addWish(h);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('« ${h.title} » ajouté aux envies.')));
    } catch (e) {
      if (!mounted) return;
      showError(context, e);
    }
  }

  Widget _trailing(MediaHit h) {
    final s = widget.store;
    final existing = s.media
        .where((m) =>
            m.kind == h.kind &&
            (m.extId == h.extId ||
                (h.kind == MediaKind.livre &&
                    normTitle(m.title) == normTitle(h.title))))
        .firstOrNull;
    var note = '';
    if (existing != null) {
      final mine = s.iWish(existing.id);
      if (existing.status == 'wish' && mine) {
        return const Icon(Icons.check_circle, color: Colors.green);
      }
      if (s.consumedBy(existing, s.userId)) {
        return Text(existing.status == 'current' ? 'En cours' : 'Fini');
      }
      if (mine) return const Icon(Icons.check_circle, color: Colors.green);
      if (existing.status != 'wish') {
        note = existing.status == 'current' ? 'En cours' : 'Fini';
      }
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (note.isNotEmpty) Text(note),
        IconButton(
          tooltip: 'Ajouter aux envies',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: () => _add(h),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chercher')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<MediaKind>(
              showSelectedIcon: false,
              segments: [
                for (final k in MediaKind.values)
                  ButtonSegment<MediaKind>(value: k, label: Text(k.plural)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                _hits = [];
                _searched = false;
                _error = null;
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              onChanged: _onTyped,
              decoration: InputDecoration(
                labelText: 'Titre',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.store,
              builder: (context, _) {
                if (_searched && _hits.isEmpty && _error == null) {
                  return const Center(child: Text('Aucun résultat.'));
                }
                return ListView(
                  children: [
                    for (final h in _hits)
                      ListTile(
                        key: ValueKey('hit-${h.kind.name}-${h.title}-${h.coverUrl}'),
                        leading: Cover(url: h.coverUrl, kind: h.kind, height: 56),
                        title: Text(h.title),
                        subtitle: (h.subtitle == null || h.subtitle!.isEmpty)
                            ? null
                            : Text(h.subtitle!),
                        trailing: _trailing(h),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
