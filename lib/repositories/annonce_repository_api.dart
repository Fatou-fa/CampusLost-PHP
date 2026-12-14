import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../models/annonce_model.dart';
import 'api_client.dart';

// Un repository isole l'accès au serveur de la présentation.
// (Même organisation que IncidentRepositoryFirebase de dakarconnect,
// mais il parle à l'API PHP annonces.php au lieu de Firestore.)
class AnnonceRepositoryApi {
  AnnonceRepositoryApi(this._api);
  final ApiClient _api;

  /// Toutes les annonces, redemandées régulièrement au serveur,
  /// les plus récentes d'abord (tri fait par MySQL : ORDER BY cree_le DESC).
  Stream<List<Annonce>> watchAnnonces() => _api.sonder(() async {
        final lignes = await _api.get('annonces.php') as List<dynamic>;
        return [
          for (final l in lignes) Annonce.fromJson(Map<String, dynamic>.from(l as Map))
        ];
      });

  /// Publie une nouvelle annonce au nom de l'utilisateur connecté.
  /// [photo] : image de l'app (assets/…) ou chemin d'une photo du téléphone.
  Future<void> addAnnonce({
    required String titre,
    required String description,
    required String type,
    required String date,
    required String categorie,
    required String lieu,
    required String auteurNom, // gardé pour la compatibilité : le serveur le calcule
    required String auteurTelephone,
    String? photo,
  }) async {
    await _api.post('annonces.php', {
      'titre': titre.trim(),
      'description': description.trim(),
      'type': type,
      'date': date.trim(),
      'categorie': categorie,
      'lieu': lieu.trim(),
      'photo': await _photoEnvoyable(photo),
    });
    _api.reveiller(); // l'accueil se met à jour tout de suite
  }

  /// Modifie une annonce existante (le serveur vérifie que c'est l'auteur).
  Future<void> updateAnnonce({
    required String annonceId,
    required String titre,
    required String description,
    required String date,
    required String categorie,
    required String lieu,
    String? photo,
  }) async {
    await _api.put('annonces.php?id=$annonceId', {
      'titre': titre.trim(),
      'description': description.trim(),
      'date': date.trim(),
      'categorie': categorie,
      'lieu': lieu.trim(),
      'photo': await _photoEnvoyable(photo),
    });
    _api.reveiller();
  }

  /// L'objet a été rendu : l'annonce passe dans « Terminées ».
  Future<void> markAsRestituee(String annonceId) async {
    await _api.post('annonces.php?id=$annonceId&action=restituer');
    _api.reveiller();
  }

  /// Supprime l'annonce. MySQL supprime aussi ses demandes et ses
  /// conversations (clés étrangères ON DELETE CASCADE).
  Future<void> deleteAnnonce(String annonceId) async {
    await _api.delete('annonces.php?id=$annonceId');
    _api.reveiller();
  }

  /// Photo à envoyer :
  ///  - photo du téléphone → texte base64 (le serveur la range dans uploads/) ;
  ///  - image de l'app (assets/…) → envoyée telle quelle ;
  ///  - photo déjà sur le serveur (http://…/uploads/x.jpg) → son chemin court.
  Future<String?> _photoEnvoyable(String? photo) async {
    if (photo == null || photo.isEmpty || photo.startsWith('assets/')) return photo;
    final i = photo.indexOf('/uploads/');
    if (photo.startsWith('http') && i >= 0) return photo.substring(i + 1);
    final octets = await XFile(photo).readAsBytes();
    if (octets.isEmpty || octets.length > 3 * 1024 * 1024) {
      throw StateError('Photo vide ou trop lourde : choisissez-en une autre.');
    }
    return 'data:image/jpeg;base64,${base64Encode(octets)}';
  }
}
