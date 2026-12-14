import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/annonce_model.dart';
import '../repositories/annonce_repository_api.dart';
import '../repositories/auth_repository.dart';

// Même client HTTP (et donc même jeton) que l'authentification
final annonceRepositoryApiProvider = Provider<AnnonceRepositoryApi>(
  (ref) => AnnonceRepositoryApi(ref.watch(authRepositoryProvider).api),
);

// AsyncValue distingue les états chargement, données et erreur.
// L'API demande d'être connecté : sans utilisateur, liste vide.
final annoncesApiProvider = StreamProvider<List<Annonce>>((ref) {
  final moi = ref.watch(authUserProvider).valueOrNull;
  if (moi == null) return Stream.value(const []);
  return ref.watch(annonceRepositoryApiProvider).watchAnnonces();
});
