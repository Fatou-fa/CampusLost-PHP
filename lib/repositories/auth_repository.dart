import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/utilisateur_model.dart';
import 'api_client.dart';

// Rôle : encapsuler l'authentification auprès de l'API PHP (auth.php).
// L'interface ne manipule ni HTTP ni JSON.
// (Même organisation que l'AuthRepository de dakarconnect.)
//
// Session : à la connexion, l'API renvoie un jeton (64 caractères).
// Il est gardé sur le téléphone (SharedPreferences) et envoyé à chaque
// requête : l'étudiant reste connecté d'un lancement à l'autre.
class AuthRepository {
  AuthRepository(this.api);
  final ApiClient api;

  static const _cleJeton = 'session_jeton';
  static const _cleProfil = 'session_profil';

  /// Utilisateur connecté (null = personne).
  Utilisateur? _actuel;
  Utilisateur? get currentUser => _actuel;

  /// Prévient le routeur et les écrans à chaque connexion / déconnexion /
  /// modification du profil.
  final _changements = StreamController<Utilisateur?>.broadcast();

  /// Flux de l'utilisateur : la valeur actuelle tout de suite, puis chaque
  /// changement (même rôle que authStateChanges de Firebase).
  Stream<Utilisateur?> get authStateChanges async* {
    yield _actuel;
    yield* _changements.stream;
  }

  /// Au lancement (dans main.dart) : relit la session gardée sur le téléphone.
  /// Le profil enregistré permet d'ouvrir l'app même hors connexion ;
  /// il est ensuite mis à jour par le serveur.
  Future<void> chargerSession() async {
    final prefs = await SharedPreferences.getInstance();
    final jeton = prefs.getString(_cleJeton);
    final profil = prefs.getString(_cleProfil);
    if (jeton == null || profil == null) return;
    api.jeton = jeton;
    _actuel = Utilisateur.fromJson(jsonDecode(profil) as Map<String, dynamic>);
    // Vérification auprès du serveur, sans bloquer le démarrage
    unawaited(_verifierSession());
  }

  Future<void> _verifierSession() async {
    try {
      final donnees = await api.get('auth.php?action=moi');
      await _enregistrer(api.jeton!, Utilisateur.fromJson(donnees));
    } on ApiException catch (e) {
      if (e.code == 401) await _effacer(); // jeton refusé : on déconnecte
    }
  }

  /// Inscription : crée le compte et ouvre la session.
  Future<void> signUp({
    required String email,
    required String password,
    required String prenom,
    required String nom,
    required String telephone,
  }) async {
    final donnees = await api.post('auth.php?action=inscription', {
      'email': email.trim(),
      'motDePasse': password,
      'prenom': prenom.trim(),
      'nom': nom.trim(),
      'telephone': telephone.trim(),
    });
    await _ouvrir(donnees);
  }

  Future<void> signIn(String email, String password) async {
    final donnees = await api.post('auth.php?action=connexion', {
      'email': email.trim(),
      'motDePasse': password,
    });
    await _ouvrir(donnees);
  }

  Future<void> signOut() async {
    try {
      await api.post('auth.php?action=deconnexion'); // le jeton est effacé côté serveur
    } on ApiException {
      // Serveur injoignable : on déconnecte quand même le téléphone
    }
    await _effacer();
  }

  /// Modifie le prénom, le nom et le téléphone de l'utilisateur connecté.
  Future<void> updateProfil({
    required String prenom,
    required String nom,
    required String telephone,
  }) async {
    final donnees = await api.put('auth.php?action=profil', {
      'prenom': prenom.trim(),
      'nom': nom.trim(),
      'telephone': telephone.trim(),
    });
    await _enregistrer(api.jeton!, Utilisateur.fromJson(donnees));
  }

  // ---------------------------------------------------------------------

  /// Réponse de l'inscription / connexion : { jeton, utilisateur }.
  Future<void> _ouvrir(dynamic donnees) async {
    await _enregistrer(
      donnees['jeton'] as String,
      Utilisateur.fromJson(Map<String, dynamic>.from(donnees['utilisateur'] as Map)),
    );
  }

  Future<void> _enregistrer(String jeton, Utilisateur utilisateur) async {
    api.jeton = jeton;
    _actuel = utilisateur;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleJeton, jeton);
    await prefs.setString(_cleProfil, jsonEncode(utilisateur.toJson()));
    _changements.add(utilisateur);
  }

  Future<void> _effacer() async {
    api.jeton = null;
    _actuel = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cleJeton);
    await prefs.remove(_cleProfil);
    _changements.add(null);
  }

  /// Traduit une erreur en phrase simple pour l'utilisateur.
  /// Les messages de l'API sont déjà en français (ApiException).
  static String messageErreur(Object e) {
    if (e is ApiException) return e.message;
    if (e is StateError) return e.message;
    return e.toString();
  }
}

/// Le repository, créé dans main.dart (après chargerSession) et fourni à
/// Riverpod avec overrideWithValue.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ApiClient()),
);

// Utilisateur connecté (null = personne), en temps réel.
final authUserProvider = StreamProvider<Utilisateur?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);
