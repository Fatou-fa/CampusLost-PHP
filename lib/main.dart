import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/routes.dart';
import 'repositories/api_client.dart';
import 'repositories/auth_repository.dart';
import 'theme/couleurs.dart';

// Point d'entrée de la version PHP / MySQL.
// 1. On relit la session gardée sur le téléphone (jeton + profil) ;
// 2. on donne ce repository à Riverpod : le routeur sait tout de suite
//    s'il faut ouvrir l'accueil ou l'écran de bienvenue.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // nécessaire pour SharedPreferences
  final auth = AuthRepository(ApiClient());
  await auth.chargerSession();
  runApp(ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
    child: const CampusLostApp(),
  ));
}

/// Racine de l'application CampusLost.
/// La configuration du routeur est détenue par Riverpod.
class CampusLostApp extends ConsumerWidget {
  const CampusLostApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'CampusLost',
      debugShowCheckedModeBanner: false, // retire le bandeau « DEBUG »
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Couleurs.marron),
        useMaterial3: true,
        // Messages flottants, au-dessus de la barre du bas
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
        // Transitions « iOS » sur tous les téléphones : l'écran glisse depuis
        // la droite, et on peut revenir en arrière en faisant glisser son doigt
        // du bord gauche vers la droite (en plus des boutons de retour).
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      // go_router gère toute la navigation
      routerConfig: ref.watch(routerProvider),
    );
  }
}
