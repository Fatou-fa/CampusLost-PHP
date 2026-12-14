import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reclamation_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/reclamation_repository_api.dart';

final reclamationRepositoryApiProvider = Provider<ReclamationRepositoryApi>(
  (ref) => ReclamationRepositoryApi(ref.watch(authRepositoryProvider).api),
);

// AsyncValue distingue les états chargement, données et erreur.
final reclamationsApiProvider = StreamProvider<List<Reclamation>>((ref) {
  final moi = ref.watch(authUserProvider).valueOrNull;
  if (moi == null) return Stream.value(const []);
  return ref.watch(reclamationRepositoryApiProvider).watchReclamations();
});
