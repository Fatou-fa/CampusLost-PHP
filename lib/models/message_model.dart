import '../config/api_config.dart';

/// Un message écrit dans une conversation (table MySQL « message »).
class Message {
  final String id;
  final String auteurId;
  final String texte;
  final DateTime heure;
  final bool lu; // vrai quand le destinataire a ouvert la conversation

  const Message({
    required this.id,
    required this.auteurId,
    required this.texte,
    required this.heure,
    this.lu = false,
  });

  factory Message.fromJson(Map<String, dynamic> d) {
    return Message(
      id: (d['id'] ?? '').toString(),
      auteurId: (d['auteurId'] ?? '').toString(),
      texte: (d['texte'] ?? '').toString(),
      heure: DateTime.tryParse((d['heure'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      lu: d['lu'] == true,
    );
  }
}

/// Une conversation entre deux étudiants, toujours au sujet d'une annonce
/// (table MySQL « conversation » ; les messages sont dans la table « message »).
///
/// Le « propriétaire » est la personne qui a publié l'annonce, le
/// « visiteur » celle qui lui écrit. Les numéros de téléphone restent
/// cachés : on peut appeler depuis l'app sans voir le numéro.
class Conversation {
  final String id;
  final String annonceId;
  final String annonceTitre;
  final String? annoncePhoto;

  final String proprietaireId;
  final String proprietaireNom;
  final String proprietaireTelephone;

  final String visiteurId;
  final String visiteurNom;
  final String visiteurTelephone;

  final List<Message> messages; // du plus ancien au plus récent
  final String? bloqueePar;     // id de celui qui a bloqué, ou null

  const Conversation({
    required this.id,
    required this.annonceId,
    required this.annonceTitre,
    this.annoncePhoto,
    required this.proprietaireId,
    required this.proprietaireNom,
    this.proprietaireTelephone = '',
    required this.visiteurId,
    required this.visiteurNom,
    this.visiteurTelephone = '',
    this.messages = const [],
    this.bloqueePar,
  });

  /// Vrai si cet utilisateur participe à la conversation.
  bool concerne(String utilisateurId) =>
      utilisateurId == proprietaireId || utilisateurId == visiteurId;

  // ---------- Vu par « moi » : l'autre personne ----------

  String autreNom(String moiId) =>
      moiId == proprietaireId ? visiteurNom : proprietaireNom;

  String autreTelephone(String moiId) =>
      moiId == proprietaireId ? visiteurTelephone : proprietaireTelephone;

  /// Nombre de messages de l'autre que je n'ai pas encore lus.
  int nonLus(String moiId) =>
      messages.where((m) => m.auteurId != moiId && !m.lu).length;

  bool get estBloquee => bloqueePar != null;

  Message? get dernier => messages.isEmpty ? null : messages.last;

  /// Lecture du JSON renvoyé par l'API (conversations.php).
  factory Conversation.fromJson(Map<String, dynamic> d) {
    final bruts = (d['messages'] as List<dynamic>?) ?? const [];
    return Conversation(
      id: (d['id'] ?? '').toString(),
      annonceId: (d['annonceId'] ?? '').toString(),
      annonceTitre: (d['annonceTitre'] ?? '').toString(),
      annoncePhoto: ApiConfig.urlPhoto(d['annoncePhoto']?.toString()),
      proprietaireId: (d['proprietaireId'] ?? '').toString(),
      proprietaireNom: (d['proprietaireNom'] ?? '').toString(),
      proprietaireTelephone: (d['proprietaireTelephone'] ?? '').toString(),
      visiteurId: (d['visiteurId'] ?? '').toString(),
      visiteurNom: (d['visiteurNom'] ?? '').toString(),
      visiteurTelephone: (d['visiteurTelephone'] ?? '').toString(),
      messages: [
        for (final m in bruts) Message.fromJson(Map<String, dynamic>.from(m as Map)),
      ],
      bloqueePar: d['bloqueePar']?.toString(),
    );
  }
}
