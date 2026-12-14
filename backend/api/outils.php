<?php
// =====================================================================
//  outils.php — fonctions utilisées par tous les fichiers de l'API
// =====================================================================

/** Envoie une réponse JSON et arrête le script. */
function repondre($donnees, int $code = 200): void
{
    http_response_code($code);
    echo json_encode($donnees, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

/** Envoie une erreur : { "erreur": "message lisible" }. */
function erreur(string $message, int $code = 400): void
{
    repondre(['erreur' => $message], $code);
}

/** Lit le corps JSON envoyé par l'application (tableau vide si aucun). */
function lireJson(): array
{
    $donnees = json_decode(file_get_contents('php://input'), true);
    return is_array($donnees) ? $donnees : [];
}

/** Vérifie que les champs obligatoires sont présents et non vides. */
function exiger(array $donnees, array $champs): void
{
    foreach ($champs as $champ) {
        if (!isset($donnees[$champ]) || trim((string) $donnees[$champ]) === '') {
            erreur("Le champ « $champ » est obligatoire");
        }
    }
}

/**
 * Retourne l'utilisateur connecté à partir de l'en-tête
 *   Authorization: Bearer <jeton>
 * Arrête la requête (erreur 401) si le jeton est absent ou inconnu.
 */
function utilisateurConnecte(): array
{
    $entete = $_SERVER['HTTP_AUTHORIZATION']
        ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
        ?? (isset($_SERVER['HTTP_X_JETON']) ? 'Bearer ' . $_SERVER['HTTP_X_JETON'] : null) // MAMP
        ?? (function_exists('apache_request_headers') ? (apache_request_headers()['Authorization'] ?? '') : '');
    if (!preg_match('/Bearer\s+([a-f0-9]{64})/i', $entete, $m)) {
        erreur('Connexion obligatoire', 401);
    }
    $req = db()->prepare('SELECT id, prenom, nom, email, telephone FROM utilisateur WHERE jeton = ?');
    $req->execute([$m[1]]);
    $utilisateur = $req->fetch();
    if (!$utilisateur) {
        erreur('Session expirée : reconnectez-vous', 401);
    }
    return $utilisateur;
}

/** « Fatou F. » : prénom + initiale du nom (nom affiché sur les annonces). */
function nomCourt(string $prenom, string $nom): string
{
    $initiale = $nom === '' ? '' : ' ' . mb_strtoupper(mb_substr($nom, 0, 1)) . '.';
    return trim($prenom . $initiale);
}

/** Date MySQL → texte ISO 8601 (lisible par DateTime.parse en Dart). */
function iso(?string $dateMysql): ?string
{
    return $dateMysql ? date('c', strtotime($dateMysql)) : null;
}

// ---------------------------------------------------------------------
//  Photos
// ---------------------------------------------------------------------

/**
 * L'application envoie la photo en texte base64 (« data:image/jpeg;base64,… »).
 * On la décode, on la range dans uploads/ et on retourne son chemin.
 * Les images fournies avec l'app (« assets/… ») sont gardées telles quelles.
 */
function enregistrerPhoto(?string $photo): ?string
{
    if ($photo === null || $photo === '' || str_starts_with($photo, 'assets/') || str_starts_with($photo, 'uploads/')) {
        return $photo ?: null;
    }
    if (!preg_match('#^data:image/(jpeg|jpg|png|webp);base64,(.+)$#s', $photo, $m)) {
        erreur('Format de photo non reconnu (JPG, PNG ou WEBP)');
    }
    $octets = base64_decode($m[2], true);
    if ($octets === false || strlen($octets) > 3 * 1024 * 1024) {
        erreur('Photo illisible ou supérieure à 3 Mo');
    }
    if (!is_dir(DOSSIER_PHOTOS)) {
        mkdir(DOSSIER_PHOTOS, 0775, true);
    }
    $nom = bin2hex(random_bytes(12)) . '.' . ($m[1] === 'png' ? 'png' : ($m[1] === 'webp' ? 'webp' : 'jpg'));
    file_put_contents(DOSSIER_PHOTOS . $nom, $octets);
    return 'uploads/' . $nom;
}

// ---------------------------------------------------------------------
//  Mise en forme JSON (noms des champs identiques aux modèles Dart)
// ---------------------------------------------------------------------

function utilisateurJson(array $u): array
{
    return [
        'id'        => (string) $u['id'],
        'prenom'    => $u['prenom'],
        'nom'       => $u['nom'],
        'email'     => $u['email'],
        'telephone' => $u['telephone'],
    ];
}

/** Requête commune : une annonce + le nom et le téléphone de son auteur. */
const SQL_ANNONCES = '
    SELECT a.*, u.prenom, u.nom, u.telephone
    FROM annonce a JOIN utilisateur u ON u.id = a.utilisateur_id';

function annonceJson(array $a): array
{
    return [
        'id'              => (string) $a['id'],
        'titre'           => $a['titre'],
        'description'     => $a['description'],
        'type'            => $a['type'],
        'statut'          => $a['statut'],
        'photoUrl'        => $a['photo_url'],
        'date'            => $a['date_objet'],
        'categorie'       => $a['categorie'],
        'lieu'            => $a['lieu'],
        'auteurId'        => (string) $a['utilisateur_id'],
        'auteurNom'       => nomCourt($a['prenom'], $a['nom']),
        'auteurTelephone' => $a['telephone'],
        'createdAt'       => iso($a['cree_le']),
    ];
}
