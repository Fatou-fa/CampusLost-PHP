import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reclamation_model.dart';
import 'annonce_provider.dart';
import 'auth_provider.dart';
import 'reclamations_api_provider.dart';

// Providers « calculés » à partir de reclamationsApiProvider.

/// Toutes mes réclamations (liste vide pendant le chargement).
final reclamationsProvider = Provider<List<Reclamation>>(
  (ref) => ref.watch(reclamationsApiProvider).valueOrNull ?? const [],
);

/// Réclamations reçues sur mes annonces, les plus récentes d'abord.
final reclamationsRecuesProvider = Provider<List<Reclamation>>((ref) {
  final mesIds = ref.watch(mesAnnoncesProvider).map((a) => a.id).toSet();
  return ref
      .watch(reclamationsProvider)
      .where((r) => mesIds.contains(r.annonceId))
      .toList()
      .reversed
      .toList();
});

/// Réclamations que j'ai envoyées, les plus récentes d'abord.
final reclamationsEnvoyeesProvider = Provider<List<Reclamation>>((ref) {
  final moi = ref.watch(authProvider);
  if (moi == null) return const [];
  return ref
      .watch(reclamationsProvider)
      .where((r) => r.demandeurId == moi.id)
      .toList()
      .reversed
      .toList();
});

/// Nombre de réclamations reçues qui attendent ma réponse (badge du bas).
final nbATraiterProvider = Provider<int>((ref) =>
    ref.watch(reclamationsRecuesProvider).where((r) => r.estEnAttente).length);

/// Ma réclamation sur une annonce, s'il y en a une (pour le détail).
final maReclamationSurProvider =
    Provider.family<Reclamation?, String>((ref, annonceId) {
  final moi = ref.watch(authProvider);
  if (moi == null) return null;
  for (final r in ref.watch(reclamationsProvider)) {
    if (r.annonceId == annonceId && r.demandeurId == moi.id) return r;
  }
  return null;
});

/// Règle de gestion : quand une demande est acceptée, les autres demandes
/// en attente sur le même objet sont refusées (un seul propriétaire).
/// Retourne les id de ces autres demandes.
List<String> autresDemandesEnAttente(
    List<Reclamation> toutes, Reclamation choisie) {
  return [
    for (final r in toutes)
      if (r.id != choisie.id && r.annonceId == choisie.annonceId && r.estEnAttente)
        r.id
  ];
}
