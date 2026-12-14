/// Adresse de l'API PHP de CampusLost.
///
/// Sur l'émulateur Android, 10.0.2.2 désigne l'ordinateur qui fait tourner
/// l'émulateur (là où XAMPP / MAMP est lancé).
///  - émulateur Android : http://10.0.2.2/campuslost/api
///  - simulateur iOS ou web : http://localhost/campuslost/api
///  - vrai téléphone : `http://<adresse IP de l'ordinateur>/campuslost/api`
///  - MAMP (port 8888) : http://10.0.2.2:8888/campuslost/api
class ApiConfig {
  // Émulateur Android + MAMP (port 8888)
  static const String baseUrl = 'http://10.0.2.2:8888/campuslost/api';

  /// Toutes les combien de secondes l'application redemande les données
  /// au serveur (pour voir les nouveaux messages, demandes et annonces).
  static const Duration rafraichissement = Duration(seconds: 5);

  /// Le serveur renvoie le chemin d'une photo (« uploads/abc.jpg ») :
  /// on en fait une adresse complète pour Image.network.
  /// Les images de l'application (« assets/… ») ne changent pas.
  static String? urlPhoto(String? chemin) {
    if (chemin == null || chemin.isEmpty) return null;
    if (chemin.startsWith('uploads/')) return '$baseUrl/$chemin';
    return chemin;
  }
}
