import '../config/api_config.dart';

/// Une annonce d'objet perdu ou trouvé (table MySQL « annonce »).
class Annonce {
  final String id;
  final String titre;
  final String description;
  final String type;       // "perdu" ou "trouve"
  final String statut;     // "active" ou "restitue"
  final String? photoUrl;  // image de l'app (assets/…), adresse http://… ou fichier local
  final String date;       // date choisie dans le formulaire, ex. : "17/11/2026"
  final String categorie;  // ex. : "Clés"
  final String lieu;       // ex. : "Resto U"
  final String auteurId;
  final String auteurNom;
  final String auteurTelephone; // pour appeler ou envoyer un SMS
  final DateTime? createdAt;    // date de publication (donnée par le serveur)

  const Annonce({
    required this.id,
    required this.titre,
    required this.description,
    required this.type,
    required this.statut,
    this.photoUrl,
    required this.date,
    required this.categorie,
    required this.lieu,
    required this.auteurId,
    required this.auteurNom,
    this.auteurTelephone = '',
    this.createdAt,
  });

  /// Vrai si l'objet a été perdu.
  bool get estPerdue => type == 'perdu';

  /// Vrai si l'objet a déjà été rendu à son propriétaire.
  bool get estRestituee => statut == 'restitue';

  /// Lecture du JSON renvoyé par l'API (annonces.php).
  factory Annonce.fromJson(Map<String, dynamic> d) {
    return Annonce(
      id: (d['id'] ?? '').toString(),
      titre: (d['titre'] ?? '').toString(),
      description: (d['description'] ?? '').toString(),
      type: (d['type'] ?? 'trouve').toString(),
      statut: (d['statut'] ?? 'active').toString(),
      // « uploads/abc.jpg » devient une adresse complète du serveur
      photoUrl: ApiConfig.urlPhoto(d['photoUrl']?.toString()),
      date: (d['date'] ?? '').toString(),
      categorie: (d['categorie'] ?? '').toString(),
      lieu: (d['lieu'] ?? '').toString(),
      auteurId: (d['auteurId'] ?? '').toString(),
      auteurNom: (d['auteurNom'] ?? '').toString(),
      auteurTelephone: (d['auteurTelephone'] ?? '').toString(),
      createdAt: DateTime.tryParse((d['createdAt'] ?? '').toString())?.toLocal(),
    );
  }
}
