/// Un signalement : une annonce ou une personne jugée abusive
/// (table MySQL « signalement »). Les signalements sont lus par l'équipe
/// CampusLost dans phpMyAdmin ; l'application ne fait qu'en envoyer.
class Signalement {
  final String cible;   // "annonce" ou "personne"
  final String cibleId;
  final String motif;   // ex. : "Tentative d'arnaque"

  const Signalement({
    required this.cible,
    required this.cibleId,
    required this.motif,
  });
}
