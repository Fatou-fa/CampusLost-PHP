import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/annonce_model.dart';
import 'annonces_api_provider.dart';
import 'auth_provider.dart';

// Providers « calculés » à partir de annoncesApiProvider.
// Ils ne parlent pas au serveur : ils filtrent la liste reçue.

/// Texte tapé dans la barre de recherche de l'accueil.
final rechercheProvider = StateProvider<String>((ref) => '');

/// Catégorie choisie sur l'accueil (null = toutes les catégories).
final categorieProvider = StateProvider<String?>((ref) => null);

/// Annonces de l'accueil : actives (pas restituées), qui correspondent à la
/// recherche (titre, lieu ou catégorie) et à la catégorie choisie.
/// whenData : on garde l'état chargement / erreur, on filtre les données.
final resultatsProvider = Provider<AsyncValue<List<Annonce>>>((ref) {
  final texte = ref.watch(rechercheProvider).toLowerCase();
  final categorie = ref.watch(categorieProvider);

  return ref.watch(annoncesApiProvider).whenData((annonces) => annonces
      .where((a) => !a.estRestituee)
      .where((a) =>
          a.titre.toLowerCase().contains(texte) ||
          a.lieu.toLowerCase().contains(texte) ||
          a.categorie.toLowerCase().contains(texte))
      .where((a) => categorie == null || a.categorie == categorie)
      .toList());
});

/// Toutes les annonces reçues (liste vide pendant le chargement).
final annoncesProvider = Provider<List<Annonce>>(
  (ref) => ref.watch(annoncesApiProvider).valueOrNull ?? const [],
);

/// Annonces publiées par l'utilisateur connecté (onglet « Mes annonces »).
final mesAnnoncesProvider = Provider<List<Annonce>>((ref) {
  final moi = ref.watch(authProvider);
  if (moi == null) return const [];
  return ref.watch(annoncesProvider).where((a) => a.auteurId == moi.id).toList();
});

/// Une annonce à partir de son id (null si elle n'existe pas ou plus).
/// « family » : un provider qui prend un paramètre → annonceParIdProvider(id).
final annonceParIdProvider = Provider.family<Annonce?, String>((ref, id) {
  for (final a in ref.watch(annoncesProvider)) {
    if (a.id == id) return a;
  }
  return null;
});
