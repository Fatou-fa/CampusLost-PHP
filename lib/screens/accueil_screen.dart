import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/categories.dart';
import '../config/routes.dart';
import '../models/annonce_model.dart';
import '../repositories/auth_repository.dart';
import '../providers/annonce_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/message_provider.dart';
import '../theme/couleurs.dart';
import '../widgets/annonce_card.dart';
import '../widgets/barre_laterale.dart';

/// Écran d'accueil : recherche, catégories et annonces récentes.
///
/// Les annonces viennent de resultatsProvider et le prénom affiché de
/// authProvider (Riverpod). Navigation : appui sur une annonce (détail) et appui sur
/// le logo (barre latérale). Le bouton « + » est dans la barre du bas.
class AccueilScreen extends ConsumerWidget {
  const AccueilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ref.watch : l'écran se redessine quand la liste, la recherche ou la
    // catégorie change
    // AsyncValue : chargement, erreur ou données (comme dans dakarconnect)
    final resultats = ref.watch(resultatsProvider);
    final categorie = ref.watch(categorieProvider);
    final prenom = ref.watch(authProvider)?.prenom ?? '';
    final messagesNonLus = ref.watch(nbMessagesNonLusProvider);

    return Scaffold(
      backgroundColor: Couleurs.fond,
      // Barre latérale : profil et déconnexion
      drawer: const BarreLaterale(),
      // ListView : toute la page défile, en-tête compris
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _enTete(context, ref, prenom, messagesNonLus),
          const SizedBox(height: 20),
          _titreSection('Catégories'),
          const SizedBox(height: 12),
          _listeCategories(ref, categorie),
          const SizedBox(height: 24),
          _titreSection(categorie ?? 'Annonces récentes',
              detail: '${resultats.valueOrNull?.length ?? 0} annonces'),
          // Lien pour revenir à la liste globale quand un filtre est actif
          if (categorie != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => ref.read(categorieProvider.notifier).state = null,
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Voir toutes les annonces'),
                style: TextButton.styleFrom(
                  foregroundColor: Couleurs.marron,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
              ),
            ),
          const SizedBox(height: 12),

          // ---------- Liste des annonces ----------
          ...resultats.when(
            data: (annonces) => _listeAnnonces(context, annonces),
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Impossible de charger les annonces.\n${AuthRepository.messageErreur(e)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),

    );
  }

  /// Les cartes des annonces, ou un message si la liste est vide.
  List<Widget> _listeAnnonces(BuildContext context, List<Annonce> annonces) {
    if (annonces.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aucune annonce pour le moment.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Couleurs.texteDiscret),
          ),
        ),
      ];
    }
    return [
      for (final annonce in annonces)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: AnnonceCard(
            annonce: annonce,
            // Ouvre le détail en lui passant l'annonce choisie
            onTap: () => context.push(Routes.detail(annonce.id)),
          ),
        ),
    ];
  }

  /// En-tête marron arrondi : logo, salutation, déconnexion et recherche.
  Widget _enTete(
      BuildContext context, WidgetRef ref, String prenom, int messagesNonLus) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      decoration: const BoxDecoration(
        color: Couleurs.marronFonce,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Row(
              children: [
                // Logo CampusLost / UGB dans un cercle beige : un appui
                // ouvre la barre latérale. Builder fournit un context situé
                // SOUS le Scaffold, nécessaire pour que Scaffold.of() le trouve.
                Builder(
                  builder: (contexteScaffold) => GestureDetector(
                    onTap: () => Scaffold.of(contexteScaffold).openDrawer(),
                    child: Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Couleurs.beigeClair,
                        shape: BoxShape.circle,
                        border: Border.all(color: Couleurs.beige, width: 2),
                      ),
                      child: Image.asset(
                          'assets/images/logo_campuslost_ugb.png'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Bonjour ${_majuscule(prenom)}',
                    style: const TextStyle(
                      color: Color(0xFFEADCC4),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Messages : icône avec le nombre de messages non lus
                IconButton(
                  tooltip: 'Messages',
                  onPressed: () => context.push(Routes.messages),
                  icon: Badge(
                    isLabelVisible: messagesNonLus > 0,
                    label: Text('$messagesNonLus'),
                    backgroundColor: const Color(0xFFC8553D),
                    // Bulle avec « … », comme l'emoji 💬 (voir en bas du fichier)
                    child: const _IconeDiscussion(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Titre en police manuscrite, avec un dégradé sur les lettres
            _titreDegrade('Bienvenue au carrefour\ndes objets'),
            const SizedBox(height: 18),
            // Barre de recherche
            TextField(
              onChanged: (texte) =>
                  ref.read(rechercheProvider.notifier).state = texte,
              decoration: InputDecoration(
                hintText: 'Rechercher un objet…',
                prefixIcon: const Icon(Icons.search, color: Couleurs.marron),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Texte dont les lettres sont colorées par un dégradé
  /// (beige clair → doré → corail).
  /// ShaderMask peint le dégradé uniquement là où il y a du texte.
  Widget _titreDegrade(String texte) {
    return ShaderMask(
      shaderCallback: (zone) => const LinearGradient(
        colors: [Color(0xFFFBF2E1), Color(0xFFE8BE6E), Color(0xFFE07A5F)],
      ).createShader(zone),
      child: Text(
        texte,
        style: const TextStyle(
          fontFamily: 'Pacifico', // déclarée dans pubspec.yaml
          fontSize: 28,
          height: 1.35,
          color: Colors.white, // obligatoire : le dégradé remplace ce blanc
        ),
      ),
    );
  }

  /// Met la première lettre en majuscule (« fatou » → « Fatou »).
  String _majuscule(String mot) {
    if (mot.isEmpty) return mot;
    return mot[0].toUpperCase() + mot.substring(1);
  }

  /// Titre de section, avec un petit texte à droite si besoin.
  Widget _titreSection(String titre, {String? detail}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            titre,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Couleurs.marronFonce,
            ),
          ),
          if (detail != null)
            Text(detail,
                style: const TextStyle(fontSize: 13, color: Couleurs.texteDiscret)),
        ],
      ),
    );
  }

  /// Catégories affichées en grille : si elles ne tiennent pas sur une ligne,
  /// elles passent à la ligne suivante (Wrap), sans défilement horizontal.
  /// La première tuile, « Toutes », affiche la liste globale des annonces.
  /// [choisie] est la catégorie sélectionnée (null = toutes).
  Widget _listeCategories(WidgetRef ref, String? choisie) {
    // Modifier un StateProvider (dans un onTap) :
    //   ref.read(categorieProvider.notifier).state = nouvelle valeur

    // 8 tuiles, 2 lignes de 4 : « Toutes » + les 7 catégories
    final categories = Categories.liste;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      // LayoutBuilder : on connaît la largeur disponible, on en déduit
      // la taille des tuiles pour que 4 tiennent sur une ligne, quel que
      // soit le téléphone.
      child: LayoutBuilder(builder: (context, contraintes) {
        const espace = 10.0; // espace entre deux tuiles
        final caseLargeur = (contraintes.maxWidth - 3 * espace) / 4;
        final taille = caseLargeur < 72 ? caseLargeur : 72.0;

        final tuiles = <Widget>[
          // Tuile « Toutes » : retire le filtre
          _tuile(
            taille: taille,
            libelle: 'Toutes',
            icone: const Icon(Icons.apps_rounded, size: 34, color: Couleurs.marron),
            estChoisie: choisie == null,
            onTap: () => ref.read(categorieProvider.notifier).state = null,
          ),
          for (final categorie in categories)
            _tuile(
              taille: taille,
              libelle: categorie[0],
              icone: Image.asset(categorie[1], fit: BoxFit.contain),
              estChoisie: categorie[0] == choisie,
              // Second appui sur la catégorie choisie : retire le filtre
              onTap: () => ref.read(categorieProvider.notifier).state =
                  categorie[0] == choisie ? null : categorie[0],
            ),
        ];

        return GridView.count(
          crossAxisCount: 4, // 4 tuiles par ligne
          shrinkWrap: true, // la grille prend juste la hauteur de ses tuiles
          physics: const NeverScrollableScrollPhysics(), // c'est la page qui défile
          padding: EdgeInsets.zero,
          mainAxisSpacing: 12,
          crossAxisSpacing: espace,
          // hauteur d'une case = carré + étiquette
          childAspectRatio: caseLargeur / (taille + 26),
          children: [for (final t in tuiles) Center(child: t)],
        );
      }),
    );
  }

  Widget _tuile({
    required double taille,
    required String libelle,
    required Widget icone,
    required bool estChoisie,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: taille,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: taille,
              height: taille,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: estChoisie ? Couleurs.beigeClair : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: estChoisie ? Couleurs.marron : Colors.transparent,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Couleurs.marronFonce.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: icone,
            ),
            const SizedBox(height: 6),
            Text(
              libelle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: Couleurs.texte,
                fontWeight: estChoisie ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icône « discussion » : une bulle blanche (pointe en bas à gauche)
/// avec trois points, comme l'emoji 💬. Construite avec des icônes
/// Material superposées (Stack), sans paquet supplémentaire.
class _IconeDiscussion extends StatelessWidget {
  const _IconeDiscussion();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.chat_bubble, size: 28, color: Colors.white),
          // Les points, un peu au-dessus du centre (la pointe est en bas)
          Padding(
            padding: EdgeInsets.only(bottom: 3),
            child: Icon(Icons.more_horiz, size: 20, color: Color(0xFF8A7D70)),
          ),
        ],
      ),
    );
  }
}
