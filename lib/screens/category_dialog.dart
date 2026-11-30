import 'package:flutter/material.dart';

import '../category_style.dart';
import '../store.dart';

/// Résultat de la fenêtre catégorie. [delete] = l'utilisateur veut la supprimer.
class CategoryDraft {
  CategoryDraft(this.name, this.color, this.icon, {this.delete = false});
  final String name;
  final int color;
  final String icon;
  final bool delete;
}

/// Crée ou modifie une catégorie : nom, couleur, icône. Retourne null si annulé.
Future<CategoryDraft?> askCategory(BuildContext context,
    {EventCategory? existing, int defaultColor = 0}) {
  return showDialog<CategoryDraft>(
    context: context,
    builder: (_) => _CategoryDialog(existing: existing, defaultColor: defaultColor),
  );
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.existing, required this.defaultColor});
  final EventCategory? existing;
  final int defaultColor;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _c =
      TextEditingController(text: widget.existing?.name ?? '');
  late int _color = widget.existing?.color ?? widget.defaultColor;
  late String _icon = widget.existing?.icon ?? 'folder';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() {
    final v = _c.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, CategoryDraft(v, _color, _icon));
  }

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(_color);
    return AlertDialog(
      title: Text(widget.existing == null ? 'Nouvelle catégorie' : 'Modifier la catégorie'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _c,
              autofocus: widget.existing == null,
              maxLength: 30,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nom',
                prefixIcon: Icon(categoryIcon(_icon), color: color),
              ),
              onSubmitted: (_) => _ok(),
            ),
            const SizedBox(height: 8),
            const Text('Couleur'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < kCategoryColors.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _color = i),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: kCategoryColors[i],
                        shape: BoxShape.circle,
                      ),
                      child: _color == i
                          ? const Icon(Icons.check, color: Colors.white, size: 18)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Icône'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in kCategoryIcons.entries)
                  GestureDetector(
                    onTap: () => setState(() => _icon = e.key),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _icon == e.key
                            ? color.withOpacity(0.18)
                            : null,
                        border: Border.all(
                            color: _icon == e.key
                                ? color
                                : Theme.of(context).dividerColor),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(e.value,
                          size: 22, color: _icon == e.key ? color : null),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (widget.existing != null)
          TextButton(
            onPressed: () =>
                Navigator.pop(context, CategoryDraft('', _color, _icon, delete: true)),
            child: Text('Supprimer',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler')),
        FilledButton(onPressed: _ok, child: const Text('OK')),
      ],
    );
  }
}
