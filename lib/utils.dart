import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// [années, mois, jours]
List<int> breakdown(DateTime from, DateTime to) {
  var y = to.year - from.year;
  var m = to.month - from.month;
  var d = to.day - from.day;
  if (d < 0) {
    m -= 1;
    d += DateTime(to.year, to.month, 0).day;
  }
  if (m < 0) {
    y -= 1;
    m += 12;
  }
  return [y, m, d];
}

/// Récurrence d'un événement.
enum EventRepeat { none, weekly, monthly, yearly }

String repeatLabel(EventRepeat r) {
  switch (r) {
    case EventRepeat.weekly:
      return 'chaque semaine';
    case EventRepeat.monthly:
      return 'chaque mois';
    case EventRepeat.yearly:
      return 'chaque année';
    case EventRepeat.none:
      return '';
  }
}

/// Ajoute des mois en gardant l'heure. Un 31 tombe le dernier jour des mois courts, un 29 février le 28.
DateTime addMonths(DateTime d, int months) {
  final total = d.year * 12 + (d.month - 1) + months;
  final y = total ~/ 12;
  final m = total % 12 + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  final day = d.day > lastDay ? lastDay : d.day;
  return DateTime(y, m, day, d.hour, d.minute);
}

DateTime _nthOccurrence(DateTime start, EventRepeat r, int k) {
  switch (r) {
    case EventRepeat.weekly:
      return DateTime(
          start.year, start.month, start.day + 7 * k, start.hour, start.minute);
    case EventRepeat.monthly:
      return addMonths(start, k);
    case EventRepeat.yearly:
      return addMonths(start, 12 * k);
    case EventRepeat.none:
      return start;
  }
}

/// Prochaine occurrence à partir de [now]. Sans récurrence : la date d'origine.
DateTime nextOccurrence(DateTime start, EventRepeat r, DateTime now) {
  if (r == EventRepeat.none || !start.isBefore(now)) return start;
  return _nthOccurrence(start, r, _nextIndex(start, r, now));
}

/// Occurrences déjà passées d'un événement récurrent, de la plus récente à la plus ancienne
/// (au plus [limit]). Vide sans récurrence ou si la date d'origine est dans le futur.
List<DateTime> pastOccurrences(DateTime start, EventRepeat r, DateTime now,
    {int limit = 12}) {
  if (r == EventRepeat.none || !start.isBefore(now)) return const [];
  final next = _nextIndex(start, r, now);
  final out = <DateTime>[];
  for (var j = next - 1; j >= 0 && out.length < limit; j--) {
    out.add(_nthOccurrence(start, r, j));
  }
  return out;
}

/// Rang de la prochaine occurrence (0 = la date d'origine).
int _nextIndex(DateTime start, EventRepeat r, DateTime now) {
  var k = 0;
  if (r == EventRepeat.weekly) {
    k = now.difference(start).inDays ~/ 7;
  } else if (r == EventRepeat.monthly) {
    k = (now.year - start.year) * 12 + now.month - start.month;
  } else if (r == EventRepeat.yearly) {
    k = now.year - start.year;
  }
  if (k < 0) k = 0;
  while (_nthOccurrence(start, r, k).isBefore(now)) {
    k++;
  }
  while (k > 0 && !_nthOccurrence(start, r, k - 1).isBefore(now)) {
    k--;
  }
  return k;
}

/// Message d'erreur lisible.
const kSessionMsg = 'Session expirée. Reconnecte-toi.';

/// Message en français pour une erreur technique (réseau, serveur, session, droits...).
String errorText(Object e) {
  if (e is String) return e;
  if (e is TimeoutException) {
    return 'Le serveur ne répond pas. Réessaie dans un instant.';
  }
  final String m;
  String? code;
  if (e is PostgrestException) {
    m = e.message;
    code = e.code;
  } else if (e is AuthException) {
    m = e.message;
  } else if (e is StorageException) {
    m = e.message;
  } else {
    m = e.toString();
  }
  final full = e.toString().toLowerCase();
  bool has(List<String> keys) => keys.any(full.contains);

  if (has(['invalid login credentials'])) return 'Email ou mot de passe incorrect.';
  if (has(['already registered'])) return 'Cet email a déjà un compte. Connecte-toi.';
  if (has(['password should be at least'])) {
    return 'Mot de passe trop court (6 caractères minimum).';
  }
  if (has(['email not confirmed'])) return 'Email pas encore confirmé.';
  if (has(['email link is invalid or has expired', 'otp_expired'])) {
    return 'Lien expiré. Redemande-en un.';
  }
  if (has(['failed host lookup', 'socketexception', 'clientexception',
      'failed to fetch', 'network is unreachable', 'connection reset',
      'connection closed', 'handshakeexception'])) {
    return 'Pas de connexion Internet.';
  }
  if (has(['timeoutexception', 'timed out', 'timeout'])) {
    return 'Le serveur ne répond pas. Réessaie dans un instant.';
  }
  if (code == 'PGRST301' ||
      code == 'PGRST303' ||
      m == 'Non connecté' ||
      has(['jwt expired', 'invalid jwt', 'jwt malformed', 'refresh_token_not_found',
        'invalid refresh token', 'refresh token not found', 'session_not_found',
        'session expired', 'statuscode: 401'])) {
    return kSessionMsg;
  }
  if (e is PostgrestException && code == 'P0001') return m; // message écrit dans le SQL
  if (has(['statuscode: 429', 'too many requests', 'rate limit', 'rate_limit'])) {
    return 'Trop d\'essais. Attends une minute.';
  }
  if (has(['statuscode: 413', 'payload too large', 'entity too large',
      'exceeded the maximum allowed size', 'too large', 'quota'])) {
    return 'Fichier trop lourd, ou espace de stockage plein.';
  }
  if (code == '42501' ||
      has(['row-level security', 'permission denied', 'not authorized',
        'statuscode: 403'])) {
    return 'Action non autorisée.';
  }
  if (has(['statuscode: 500', 'statuscode: 502', 'statuscode: 503', 'statuscode: 504',
      'status: 500', 'status: 502', 'status: 503', 'status: 504', 'code: 502',
      'code: 503', 'code: 504', 'bad gateway', 'service unavailable',
      'gateway timeout', 'internal server error', 'could not connect to server',
      'connection refused', 'upstream'])) {
    return 'Le serveur a un souci. Réessaie dans un instant.';
  }
  if (e is AuthException) return m; // connexion : on garde le texte pour diagnostiquer
  return 'Erreur inattendue${code != null && code.isNotEmpty ? ' ($code)' : ''}.';
}

bool isUnexpectedError(String text) => text.startsWith('Erreur inattendue');

/// La table ou la colonne n'existe pas encore (fichier SQL pas encore lancé).
bool isMissingTable(Object e) {
  if (e is! PostgrestException) return false;
  const codes = {'42P01', '42703', '42883', 'PGRST205', 'PGRST204', 'PGRST202'};
  if (codes.contains(e.code)) return true;
  final l = e.message.toLowerCase();
  return l.contains('does not exist') || l.contains('schema cache');
}

/// Petite boîte de dialogue avec un champ texte. Renvoie null si annulé.
Future<String?> askText(BuildContext context, String title, String initial) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: 80,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('OK')),
      ],
    ),
  );
}

/// Les 5 dernières erreurs rencontrées, pour l'écran Diagnostic.
class ErrorLog {
  static final List<String> items = [];

  static void add(Object e, [String? where]) {
    final n = DateTime.now();
    final t = '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
    var detail = '${e.runtimeType}: $e';
    if (detail.length > 300) detail = detail.substring(0, 300);
    items.insert(0, '$t${where == null ? '' : ' ($where)'}\n${errorText(e)}\n$detail');
    if (items.length > 5) items.removeLast();
  }
}
