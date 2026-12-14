/// Un utilisateur de CampusLost (table MySQL « utilisateur »).
///
/// Le mot de passe n'est jamais renvoyé par l'API : il reste haché dans
/// la base de données.
class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String telephone; // texte, pour garder le +221

  const Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.telephone,
  });

  /// Lecture du JSON renvoyé par l'API (auth.php).
  factory Utilisateur.fromJson(Map<String, dynamic> d) {
    return Utilisateur(
      id: (d['id'] ?? '').toString(),
      nom: (d['nom'] ?? '').toString(),
      prenom: (d['prenom'] ?? '').toString(),
      email: (d['email'] ?? '').toString(),
      telephone: (d['telephone'] ?? '').toString(),
    );
  }

  /// Pour garder le profil sur le téléphone entre deux lancements.
  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
      };
}
