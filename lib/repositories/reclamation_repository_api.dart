import '../models/annonce_model.dart';
import '../models/reclamation_model.dart';
import 'api_client.dart';

// Un repository isole l'accès au serveur de la présentation.
// Il parle à l'API PHP reclamations.php.
class ReclamationRepositoryApi {
  ReclamationRepositoryApi(this._api);
  final ApiClient _api;

  /// Les demandes où j'interviens (envoyées ou reçues), redemandées
  /// régulièrement, de la plus ancienne à la plus récente.
  /// Le serveur ne renvoie que les miennes : le détail secret reste privé.
  Stream<List<Reclamation>> watchReclamations() => _api.sonder(() async {
        final lignes = await _api.get('reclamations.php') as List<dynamic>;
        return [
          for (final l in lignes) Reclamation.fromJson(Map<String, dynamic>.from(l as Map))
        ];
      });

  /// Envoie une demande « cet objet est à moi ».
  Future<void> addReclamation({
    required Annonce annonce,
    required String demandeurNom, // gardé pour la compatibilité : le serveur le calcule
    required String demandeurTelephone,
    required String message,
    required String detail,
  }) async {
    await _api.post('reclamations.php', {
      'annonceId': annonce.id,
      'message': message.trim(),
      'detail': detail.trim(),
    });
    _api.reveiller();
  }

  /// Accepte une demande. Le serveur fait tout dans une transaction MySQL :
  /// la demande est acceptée, les autres demandes en attente sur l'objet
  /// sont refusées et l'annonce passe dans « Terminées ».
  /// [autresEnAttente] n'est pas envoyé : le serveur les retrouve lui-même.
  Future<void> acceptReclamation(Reclamation choisie, List<String> autresEnAttente) async {
    await _api.post('reclamations.php?id=${choisie.id}&action=accepter');
    _api.reveiller();
  }

  Future<void> refuseReclamation(String reclamationId) async {
    await _api.post('reclamations.php?id=$reclamationId&action=refuser');
    _api.reveiller();
  }

  /// Rien à faire : en supprimant l'annonce, MySQL supprime ses demandes
  /// (ON DELETE CASCADE). Gardée pour que les écrans n'aient pas à changer.
  Future<void> deleteReclamations(List<String> ids) async {}
}
