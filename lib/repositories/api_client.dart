import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Erreur renvoyée par l'API : { "erreur": "message lisible" }.
class ApiException implements Exception {
  ApiException(this.message, [this.code = 0]);
  final String message;
  final int code; // code HTTP (401 = non connecté, 403 = interdit…)

  @override
  String toString() => message;
}

/// Rôle : faire les requêtes HTTP vers l'API PHP.
///
/// Toutes les requêtes passent par ici :
///  - le jeton de session est ajouté dans l'en-tête Authorization ;
///  - les données partent et reviennent en JSON ;
///  - une réponse d'erreur devient une ApiException avec un message lisible.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;

  /// Jeton de la session en cours (null = personne n'est connecté).
  String? jeton;

  /// « Réveil » : après une modification, on prévient les écrans de
  /// redemander les données tout de suite, sans attendre 5 secondes.
  final _reveil = StreamController<void>.broadcast();
  void reveiller() => _reveil.add(null);

  Map<String, String> get _entetes => {
        'Content-Type': 'application/json; charset=utf-8',
        if (jeton != null) 'Authorization': 'Bearer $jeton',
        // MAMP ne transmet pas toujours « Authorization » à PHP
        if (jeton != null) 'X-Jeton': jeton!,
      };

  Uri _url(String chemin) => Uri.parse('${ApiConfig.baseUrl}/$chemin');

  Future<dynamic> get(String chemin) =>
      _envoyer(() => _http.get(_url(chemin), headers: _entetes));

  Future<dynamic> post(String chemin, [Map<String, dynamic>? corps]) => _envoyer(
      () => _http.post(_url(chemin), headers: _entetes, body: jsonEncode(corps ?? {})));

  Future<dynamic> put(String chemin, Map<String, dynamic> corps) => _envoyer(
      () => _http.put(_url(chemin), headers: _entetes, body: jsonEncode(corps)));

  Future<dynamic> delete(String chemin) =>
      _envoyer(() => _http.delete(_url(chemin), headers: _entetes));

  /// Envoie la requête, décode le JSON et transforme les erreurs.
  Future<dynamic> _envoyer(Future<http.Response> Function() requete) async {
    final http.Response reponse;
    try {
      reponse = await requete().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Le serveur ne répond pas');
    } catch (_) {
      throw ApiException('Impossible de joindre le serveur CampusLost');
    }

    final texte = utf8.decode(reponse.bodyBytes); // accents corrects
    final donnees = texte.isEmpty ? null : jsonDecode(texte);
    if (reponse.statusCode >= 400) {
      final message = donnees is Map && donnees['erreur'] != null
          ? donnees['erreur'].toString()
          : 'Erreur du serveur (${reponse.statusCode})';
      throw ApiException(message, reponse.statusCode);
    }
    return donnees;
  }

  /// Flux qui redemande les données régulièrement (« polling »).
  ///
  /// Avec Firebase, le serveur prévient l'application à chaque changement.
  /// Avec une API PHP classique, c'est l'application qui redemande :
  /// tout de suite, puis toutes les [ApiConfig.rafraichissement], ou dès
  /// qu'une modification appelle reveiller().
  Stream<T> sonder<T>(Future<T> Function() lire) async* {
    while (true) {
      try {
        yield await lire();
      } catch (e, pile) {
        // L'erreur est transmise à l'écran, puis on réessaie au tour suivant
        yield* Stream<T>.error(e, pile);
      }
      await Future.any([
        Future<void>.delayed(ApiConfig.rafraichissement),
        _reveil.stream.first,
      ]);
    }
  }
}
