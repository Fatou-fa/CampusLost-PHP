import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/utilisateur_model.dart';
import '../repositories/auth_repository.dart';

// Les actions (connexion, inscription, déconnexion, profil) se font
// directement sur le repository, comme dans dakarconnect :
//   ref.read(authRepositoryProvider).signIn(email, motDePasse)
// Ce fichier ne fait que lire l'utilisateur connecté.

/// Profil de l'utilisateur connecté (null = personne).
/// Avec l'API PHP, le profil arrive avec la session : c'est le même flux.
final utilisateurProvider = authUserProvider;

/// Raccourci pour les écrans : le profil, ou null si personne n'est connecté.
///   final moi = ref.watch(authProvider);
final authProvider = Provider<Utilisateur?>(
  (ref) => ref.watch(authUserProvider).valueOrNull,
);
