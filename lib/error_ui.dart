import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'store.dart';
import 'update.dart';
import 'utils.dart';

/// Affiche une erreur en bas de l'écran. Pour une erreur inconnue, un bouton
/// « Copier le détail » permet de l'envoyer pour diagnostic.
void showError(BuildContext context, Object e) {
  final text = errorText(e);
  if (e is! String) ErrorLog.add(e);
  final unknown = e is! String && isUnexpectedError(text);
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(text),
    duration: Duration(seconds: unknown ? 10 : 4),
    action: unknown
        ? SnackBarAction(
            label: 'Copier le détail',
            onPressed: () => Clipboard.setData(
                ClipboardData(text: '$text\n${e.runtimeType}: $e')),
          )
        : null,
  ));
}

/// Bandeau en haut de l'appli quand le chargement des données a échoué.
class LoadBanner extends StatelessWidget {
  const LoadBanner({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final msg = store.loadIssue;
        if (msg == null) return const SizedBox.shrink();
        final scheme = Theme.of(context).colorScheme;
        final session = store.issueIsSession;
        final color = scheme.onErrorContainer;
        return Material(
          color: scheme.errorContainer,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off, size: 18, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        session ? msg : '$msg Données peut-être pas à jour.',
                        style: TextStyle(color: color),
                      ),
                    ),
                    TextButton(
                      onPressed: store.refreshing
                          ? null
                          : (session ? store.signOut : store.refresh),
                      child: Text(session ? 'Se reconnecter' : 'Réessayer'),
                    ),
                  ],
                ),
              ),
              if (store.refreshing) const LinearProgressIndicator(minHeight: 2),
            ],
          ),
        );
      },
    );
  }
}

/// Remplace une image qui n'a pas pu être téléchargée. Toucher pour réessayer.
class ImageUnavailable extends StatelessWidget {
  const ImageUnavailable({super.key, required this.onRetry, this.big = false});
  final VoidCallback onRetry;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onRetry,
      child: Container(
        color: Colors.grey.shade200,
        padding: big ? const EdgeInsets.all(24) : EdgeInsets.zero,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.broken_image_outlined, color: Colors.grey),
              if (big) ...[
                const SizedBox(height: 8),
                Text('Image indisponible. Toucher pour réessayer.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Écran Diagnostic : version de l'appli et dernières erreurs, à copier pour me les envoyer.
Future<void> showDiagnostic(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  final logs = ErrorLog.items;
  final text = 'Nous, ${appBuild == 0 ? 'version web' : 'build $appBuild'}\n\n'
      '${logs.isEmpty ? 'Aucune erreur depuis l\'ouverture.' : logs.join('\n\n')}';
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Diagnostic'),
      content: SingleChildScrollView(child: SelectableText(text)),
      actions: [
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (ctx.mounted) Navigator.pop(ctx);
            messenger.showSnackBar(const SnackBar(content: Text('Copié.')));
          },
          child: const Text('Copier'),
        ),
        FilledButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
      ],
    ),
  );
}
