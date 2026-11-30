import 'package:http/http.dart' as http;

/// Client HTTP qui abandonne un appel resté sans réponse (20 s, ou 60 s pour les fichiers).
/// Sans ça, un serveur lent laisse l'appli tourner dans le vide.
class TimeoutClient extends http.BaseClient {
  TimeoutClient([http.Client? inner]) : _inner = inner ?? http.Client();
  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final fichier = request.url.path.contains('/storage/v1/');
    return _inner.send(request).timeout(Duration(seconds: fichier ? 60 : 20));
  }

  @override
  void close() => _inner.close();
}
