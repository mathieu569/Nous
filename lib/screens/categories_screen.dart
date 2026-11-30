import 'package:flutter/material.dart';

import '../category_style.dart';
import '../store.dart';
import '../utils.dart';
import 'category_dialog.dart';

/// Gérer les catégories d'événements : créer, modifier (nom, couleur, icône), supprimer.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key, required this.store});
  final AppStore store;

  void _snack(BuildContext context, Object e) {
    if (!context.mounted) return;
    final text = e is String ? e : errorText(e);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _add(BuildContext context) async {
    final d = await askCategory(context,
        defaultColor: store.categories.length % kCategoryColors.length);
    if (d == null || d.delete) return;
    try {
      await store.addCategory(d.name, color: d.color, icon: d.icon);
    } catch (e) {
      if (context.mounted) _snack(context, e);
    }
  }

  Future<void> _edit(BuildContext context, EventCategory c) async {
    final d = await askCategory(context, existing: c);
    if (d == null || !context.mounted) return;
    try {
      if (d.delete) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Supprimer « ${c.name} » ?'),
            content: const Text('Les événements restent, sans catégorie.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Annuler')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Supprimer')),
            ],
          ),
        );
        if (ok == true) await store.removeCategory(c);
      } else {
        await store.updateCategory(c, name: d.name, color: d.color, icon: d.icon);
      }
    } catch (e) {
      if (context.mounted) _snack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catégories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle catégorie'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.categories.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Aucune catégorie. Créez-en une pour ranger vos événements.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              for (final c in store.categories)
                ListTile(
                  key: ValueKey('cat-${c.id}'),
                  leading: CircleAvatar(
                    backgroundColor: categoryColor(c.color).withOpacity(0.16),
                    child: Icon(categoryIcon(c.icon), color: categoryColor(c.color)),
                  ),
                  title: Text(c.name),
                  subtitle: Text(
                      '${store.events.where((e) => e.categoryId == c.id).length} événement(s)'),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _edit(context, c),
                ),
            ],
          );
        },
      ),
    );
  }
}
