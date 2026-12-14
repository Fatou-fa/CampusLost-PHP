import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campuslost/main.dart';
import 'package:campuslost/models/annonce_model.dart';
import 'package:campuslost/models/reclamation_model.dart';
import 'package:campuslost/models/utilisateur_model.dart';
import 'package:campuslost/providers/annonce_provider.dart';
import 'package:campuslost/providers/annonces_api_provider.dart';
import 'package:campuslost/providers/messages_api_provider.dart';
import 'package:campuslost/providers/reclamation_provider.dart';
import 'package:campuslost/providers/reclamations_api_provider.dart';
import 'package:campuslost/repositories/auth_repository.dart';

// =====================================================================
//  Faux objets : les tests ne parlent pas au serveur PHP.
//  « Fake » (fourni par flutter_test) : on ne réécrit que ce qui sert.
// =====================================================================

class FauxAuth extends Fake implements AuthRepository {
  FauxAuth(this.utilisateur);
  final Utilisateur? utilisateur;
  @override
  Utilisateur? get currentUser => utilisateur;
  @override
  Stream<Utilisateur?> get authStateChanges => Stream.value(utilisateur);
}

const fatou = Utilisateur(
  id: '6',
  nom: 'Fall',
  prenom: 'Fatou',
  email: 'fatou@ugb.edu.sn',
  telephone: '770000001',
);

Annonce annonceTest(String id, String statut) => Annonce(
      id: id,
      titre: 'Objet $id',
      description: '',
      type: 'trouve',
      statut: statut,
      date: 'Lundi',
      categorie: 'Clés',
      lieu: 'Resto U',
      auteurId: '6',
      auteurNom: 'Fatou F.',
    );

Reclamation demande(String id, String statut) => Reclamation(
      id: id,
      message: '',
      statut: statut,
      annonceId: '12',
      annonceTitre: 'Écouteurs sans fil',
      proprietaireId: '6',
      demandeurId: '1$id',
      demandeurNom: 'Étudiant $id',
      date: DateTime(2026, 12, 8),
    );

/// Lance l'application avec ou sans utilisateur connecté.
Future<void> lancerApp(WidgetTester tester, {bool connecte = false}) async {
  final utilisateur = connecte ? fatou : null;
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(FauxAuth(utilisateur)),
      authUserProvider.overrideWith((ref) => Stream.value(utilisateur)),
      annoncesApiProvider
          .overrideWith((ref) => Stream.value([annonceTest('1', 'active')])),
      reclamationsApiProvider.overrideWith((ref) => Stream.value(const [])),
      conversationsApiProvider.overrideWith((ref) => Stream.value(const [])),
    ],
    child: const CampusLostApp(),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Sans session : écran de bienvenue', (tester) async {
    await lancerApp(tester);
    expect(find.text('Créer un compte'), findsOneWidget);
    expect(find.text("J'ai déjà un compte"), findsOneWidget);
  });

  testWidgets('Avec session : accueil et barre du bas', (tester) async {
    await lancerApp(tester, connecte: true);
    expect(find.text('Bonjour Fatou'), findsOneWidget);
    expect(find.text('Catégories'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  test("L'accueil cache les annonces restituées", () async {
    final conteneur = ProviderContainer(overrides: [
      annoncesApiProvider.overrideWith((ref) => Stream.value([
            annonceTest('1', 'active'),
            annonceTest('2', 'restitue'),
          ])),
    ]);
    addTearDown(conteneur.dispose);
    await conteneur.read(annoncesApiProvider.future); // attend les données

    final resultats = conteneur.read(resultatsProvider).value!;
    expect(resultats.length, 1);
    expect(resultats.any((a) => a.estRestituee), isFalse);
  });

  test('Accepter une demande refuse les autres en attente sur le même objet', () {
    final choisie = demande('1', 'en_attente');
    final toutes = [choisie, demande('2', 'en_attente'), demande('3', 'refusee')];
    expect(autresDemandesEnAttente(toutes, choisie), ['2']);
  });
}
