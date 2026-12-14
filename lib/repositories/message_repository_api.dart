import '../models/message_model.dart';
import '../models/signalement_model.dart';
import 'api_client.dart';

// Un repository isole l'accès au serveur de la présentation.
// Il parle aux API PHP conversations.php et signalements.php.
class MessageRepositoryApi {
  MessageRepositoryApi(this._api);
  final ApiClient _api;

  /// Mes conversations et leurs messages, redemandées régulièrement :
  /// un message de l'autre personne apparaît en quelques secondes.
  Stream<List<Conversation>> watchConversations() => _api.sonder(() async {
        final lignes = await _api.get('conversations.php') as List<dynamic>;
        return [
          for (final l in lignes) Conversation.fromJson(Map<String, dynamic>.from(l as Map))
        ];
      });

  /// Ouvre (ou crée) la conversation sur une annonce et retourne son id.
  /// C'est le serveur qui donne l'id (AUTO_INCREMENT de MySQL) : il faut
  /// donc attendre sa réponse (Future), contrairement à Firebase.
  /// - si je ne suis pas l'auteur de l'annonce : j'écris à l'auteur ;
  /// - si je suis l'auteur : j'écris à [visiteurId].
  Future<String> openConversation({
    required String annonceId,
    required String visiteurId,
  }) async {
    final donnees = await _api.post('conversations.php', {
      'annonceId': annonceId,
      'visiteurId': visiteurId,
    });
    _api.reveiller();
    return donnees['id'].toString();
  }

  Future<void> sendMessage(String conversationId, String texte) async {
    await _api.post('conversations.php?id=$conversationId&action=message', {
      'texte': texte.trim(),
    });
    _api.reveiller(); // le message apparaît tout de suite
  }

  /// Marque comme lus les messages reçus dans la conversation.
  Future<void> markAsRead(Conversation conversation) async {
    await _api.post('conversations.php?id=${conversation.id}&action=lu');
    _api.reveiller();
  }

  Future<void> blockConversation(String conversationId) async {
    await _api.post('conversations.php?id=$conversationId&action=bloquer');
    _api.reveiller();
  }

  Future<void> unblockConversation(String conversationId) async {
    await _api.post('conversations.php?id=$conversationId&action=debloquer');
    _api.reveiller();
  }

  /// Envoie un signalement à l'équipe CampusLost.
  Future<void> addSignalement(Signalement s) async {
    await _api.post('signalements.php', {
      'cible': s.cible,
      'cibleId': s.cibleId,
      'motif': s.motif,
    });
  }
}
