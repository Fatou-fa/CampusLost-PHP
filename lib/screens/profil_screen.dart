import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/routes.dart';
import '../providers/annonce_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/message_provider.dart';
import '../providers/reclamation_provider.dart';
import '../theme/couleurs.dart';
import '../utils/actions.dart';

/// Onglet « Profil » : identité de l'étudiant, statistiques et menu.
///
/// Organisation de l'écran (de haut en bas) :
///  1. En-tête en dégradé : avatar, nom, e-mail, téléphone ;
///  2. Carte de statistiques qui chevauche l'en-tête ;
///  3. Menu en deux sections : « Mon activité » et « Mon compte » ;
///  4. Bouton de déconnexion et version de l'application.
class ProfilScreen extends ConsumerWidget {
  const ProfilScreen({super.key});

  // Couleurs des pastilles d'icônes (mêmes teintes que « Perdu » / « Trouvé »)
  static const _vert = Color(0xFF2F6A4C);
  static const _corail = Color(0xFFC8553D);
  static const _rouge = Color(0xFFB3261E);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moi = ref.watch(authProvider);
    final mesAnnonces = ref.watch(mesAnnoncesProvider);
    final nbDemandes = ref.watch(reclamationsRecuesProvider).length;
    final nbATraiter = ref.watch(nbATraiterProvider);
    final nbNonLus = ref.watch(nbMessagesNonLusProvider);

    final prenom = majuscule(moi?.prenom ?? '');
    final nom = majuscule(moi?.nom ?? '');
    final nbEnCours = mesAnnonces.where((a) => !a.estRestituee).length;
    final nbTerminees = mesAnnonces.length - nbEnCours;

    // go vers un onglet : go_router affiche l'onglet correspondant
    void allerA(String onglet) => context.go(onglet);

    return Scaffold(
      backgroundColor: Couleurs.fond,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _enTete(
              context,
              prenom,
              nom,
              moi?.email ?? '',
              moi?.telephone ?? '',
            ),

            // Transform.translate remonte la carte sur l'en-tête (effet de
            // chevauchement) sans changer la place réservée dans la colonne.
            Transform.translate(
              offset: const Offset(0, -38),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _carteStatistiques(
                  nbEnCours: nbEnCours,
                  nbTerminees: nbTerminees,
                  nbDemandes: nbDemandes,
                  onAnnonces: () => allerA(Routes.mesAnnonces),
                  onDemandes: () => allerA(Routes.reclamations),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------- Mon activité ----------
                  _titreSection('Mon activité'),
                  _blocMenu([
                    _ligneMenu(
                      icone: Icons.inventory_2_outlined,
                      couleur: Couleurs.marron,
                      libelle: 'Mes annonces',
                      detail: "Objets que j'ai publiés",
                      onTap: () => allerA(Routes.mesAnnonces),
                    ),
                    _ligneMenu(
                      icone: Icons.chat_bubble_outline_rounded,
                      couleur: _vert,
                      libelle: 'Messages',
                      detail: 'Mes conversations',
                      badge: nbNonLus,
                      onTap: () => context.push(Routes.messages),
                    ),
                    _ligneMenu(
                      icone: Icons.inbox_outlined,
                      couleur: _corail,
                      libelle: 'Demandes de récupération',
                      detail: "« C'est à moi » reçus et envoyés",
                      badge: nbATraiter,
                      onTap: () => allerA(Routes.reclamations),
                    ),
                  ]),
                  const SizedBox(height: 22),

                  // ---------- Mon compte ----------
                  _titreSection('Mon compte'),
                  _blocMenu([
                    _ligneMenu(
                      icone: Icons.edit_outlined,
                      couleur: Couleurs.marron,
                      libelle: 'Modifier mon profil',
                      detail: 'Nom, prénom, téléphone',
                      onTap: () => context.push(Routes.modifierProfil),
                    ),
                    _ligneMenu(
                      icone: Icons.info_outline_rounded,
                      couleur: Couleurs.texteDiscret,
                      libelle: 'À propos de CampusLost',
                      detail: 'Version, équipe, licences',
                      onTap: () => _aPropos(context),
                    ),
                  ]),
                  const SizedBox(height: 26),

                  // ---------- Déconnexion ----------
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => confirmerDeconnexion(context, ref),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Se déconnecter'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _rouge,
                        side: BorderSide(color: _rouge.withValues(alpha: 0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: Text(
                      'CampusLost 1.0 · Université Gaston Berger',
                      style: TextStyle(
                        fontSize: 12,
                        color: Couleurs.texteDiscret,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  //  En-tête
  // =====================================================================

  /// En-tête en dégradé marron : avatar avec initiales, nom et coordonnées.
  /// Le bas est plus haut que nécessaire pour laisser la carte de
  /// statistiques le chevaucher.
  Widget _enTete(
    BuildContext context,
    String prenom,
    String nom,
    String email,
    String telephone,
  ) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Couleurs.marron, Couleurs.marronFonce],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Stack(
        children: [
          // Deux cercles décoratifs, très discrets
          Positioned(top: -40, right: -30, child: _cercleDecor(150)),
          Positioned(bottom: 10, left: -50, child: _cercleDecor(120)),

          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 64),
              child: Column(
                children: [
                  // Barre du haut : titre + raccourci « modifier »
                  Row(
                    children: [
                      const Text(
                        'Mon profil',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Modifier mon profil',
                        onPressed: () => context.push(Routes.modifierProfil),
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Avatar : initiales dans un cercle beige, anneau clair
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Couleurs.beige.withValues(alpha: 0.6),
                        width: 2,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: Couleurs.beige,
                      child: Text(
                        initiales('$prenom $nom'),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Couleurs.marronFonce,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '$prenom $nom'.trim(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Communauté UGB · Saint-Louis',
                    style: TextStyle(
                      fontSize: 13,
                      color: Couleurs.beige.withValues(alpha: 0.95),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Coordonnées dans de petites pastilles
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (email.isNotEmpty)
                        _pastille(Icons.mail_outline_rounded, email),
                      if (telephone.isNotEmpty)
                        _pastille(Icons.phone_outlined, telephone),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cercleDecor(double taille) => Container(
    width: taille,
    height: taille,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: 0.05),
    ),
  );

  /// Petite pastille translucide : icône + texte (e-mail, téléphone).
  Widget _pastille(IconData icone, String texte) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            texte,
            style: const TextStyle(fontSize: 13, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  //  Statistiques
  // =====================================================================

  /// Une seule carte blanche, trois chiffres séparés par des traits.
  Widget _carteStatistiques({
    required int nbEnCours,
    required int nbTerminees,
    required int nbDemandes,
    required VoidCallback onAnnonces,
    required VoidCallback onDemandes,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Couleurs.marronFonce.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      // IntrinsicHeight : les traits verticaux prennent la hauteur des colonnes
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _statistique(
                Icons.campaign_outlined,
                Couleurs.marron,
                '$nbEnCours',
                'En cours',
                onAnnonces,
              ),
            ),
            const VerticalDivider(width: 1, color: Couleurs.bordure),
            Expanded(
              child: _statistique(
                Icons.check_circle_outline_rounded,
                _vert,
                '$nbTerminees',
                nbTerminees > 1 ? 'Terminées' : 'Terminée',
                onAnnonces,
              ),
            ),
            const VerticalDivider(width: 1, color: Couleurs.bordure),
            Expanded(
              child: _statistique(
                Icons.inbox_outlined,
                _corail,
                '$nbDemandes',
                nbDemandes > 1 ? 'Demandes' : 'Demande',
                onDemandes,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statistique(
    IconData icone,
    Color couleur,
    String chiffre,
    String libelle,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Icon(icone, size: 22, color: couleur),
            const SizedBox(height: 6),
            Text(
              chiffre,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Couleurs.marronFonce,
              ),
            ),
            Text(
              libelle,
              style: const TextStyle(
                fontSize: 12,
                color: Couleurs.texteDiscret,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  //  Menu
  // =====================================================================

  Widget _titreSection(String titre) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      titre.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: Couleurs.texteDiscret,
      ),
    ),
  );

  /// Carte blanche qui regroupe des lignes, séparées par un trait fin.
  Widget _blocMenu(List<Widget> lignes) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Couleurs.bordure),
      ),
      child: Column(
        children: [
          for (var i = 0; i < lignes.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 70, color: Couleurs.bordure),
            lignes[i],
          ],
        ],
      ),
    );
  }

  /// Une ligne du menu : pastille d'icône colorée, libellé, petite
  /// explication, badge facultatif (nombre à traiter) et flèche.
  Widget _ligneMenu({
    required IconData icone,
    required Color couleur,
    required String libelle,
    required String detail,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: couleur.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icone, size: 21, color: couleur),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    libelle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Couleurs.texte,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Couleurs.texteDiscret,
                    ),
                  ),
                ],
              ),
            ),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _corail,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: Couleurs.texteDiscret,
            ),
          ],
        ),
      ),
    );
  }

  /// Fenêtre « À propos » fournie par Flutter (avec la liste des licences).
  void _aPropos(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'CampusLost',
      applicationVersion: '1.0.0',
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset('assets/images/icone_app_ugb.png', width: 52),
      ),
      children: const [
        SizedBox(height: 8),
        Text(
          'Objets perdus et trouvés sur le campus de '
          "l'Université Gaston Berger de Saint-Louis.",
        ),
        SizedBox(height: 12),
        Text('Réalisé par Fatou Fall et Gilbert Ngor Thiomby Diouf'),
        Text('GIT3 — IPSL, cours de développement mobile'),
      ],
    );
  }
}
