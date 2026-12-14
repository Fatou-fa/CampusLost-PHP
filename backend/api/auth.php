<?php
// =====================================================================
//  auth.php — comptes et session
//
//  POST auth.php?action=inscription   { prenom, nom, email, telephone, motDePasse }
//  POST auth.php?action=connexion     { email, motDePasse }
//  GET  auth.php?action=moi           (jeton)  → le profil connecté
//  PUT  auth.php?action=profil        (jeton)  { prenom, nom, telephone }
//  POST auth.php?action=deconnexion   (jeton)
//
//  Réponse de l'inscription et de la connexion :
//    { "jeton": "…64 caractères…", "utilisateur": { id, prenom, nom, email, telephone } }
// =====================================================================
require __DIR__ . '/config.php';

$action = $_GET['action'] ?? '';
$corps  = lireJson();

/** Crée un nouveau jeton de session pour l'utilisateur et le retourne. */
function ouvrirSession(int $id): string
{
    $jeton = bin2hex(random_bytes(32)); // 64 caractères aléatoires
    db()->prepare('UPDATE utilisateur SET jeton = ? WHERE id = ?')->execute([$jeton, $id]);
    return $jeton;
}

switch ($action) {

    // ---------------------------------------------------------------
    case 'inscription':
        exiger($corps, ['prenom', 'nom', 'email', 'motDePasse']);
        $email = mb_strtolower(trim($corps['email']));
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            erreur('Adresse e-mail invalide');
        }
        if (mb_strlen($corps['motDePasse']) < 6) {
            erreur('Mot de passe trop faible (6 caractères minimum)');
        }
        $existe = db()->prepare('SELECT id FROM utilisateur WHERE email = ?');
        $existe->execute([$email]);
        if ($existe->fetch()) {
            erreur('Un compte existe déjà avec cet e-mail', 409);
        }
        db()->prepare('INSERT INTO utilisateur (prenom, nom, email, telephone, mot_de_passe) VALUES (?, ?, ?, ?, ?)')
            ->execute([
                trim($corps['prenom']),
                trim($corps['nom']),
                $email,
                trim($corps['telephone'] ?? ''),
                password_hash($corps['motDePasse'], PASSWORD_DEFAULT), // mot de passe haché
            ]);
        $id = (int) db()->lastInsertId();
        repondre([
            'jeton'       => ouvrirSession($id),
            'utilisateur' => utilisateurJson([
                'id' => $id, 'prenom' => trim($corps['prenom']), 'nom' => trim($corps['nom']),
                'email' => $email, 'telephone' => trim($corps['telephone'] ?? ''),
            ]),
        ], 201);

    // ---------------------------------------------------------------
    case 'connexion':
        exiger($corps, ['email', 'motDePasse']);
        $req = db()->prepare('SELECT * FROM utilisateur WHERE email = ?');
        $req->execute([mb_strtolower(trim($corps['email']))]);
        $u = $req->fetch();
        // password_verify compare le mot de passe saisi avec le hachage
        if (!$u || !password_verify($corps['motDePasse'], $u['mot_de_passe'])) {
            erreur('Email ou mot de passe incorrect', 401);
        }
        repondre(['jeton' => ouvrirSession((int) $u['id']), 'utilisateur' => utilisateurJson($u)]);

    // ---------------------------------------------------------------
    case 'moi':
        repondre(utilisateurJson(utilisateurConnecte()));

    // ---------------------------------------------------------------
    case 'profil':
        $moi = utilisateurConnecte();
        exiger($corps, ['prenom', 'nom']);
        db()->prepare('UPDATE utilisateur SET prenom = ?, nom = ?, telephone = ? WHERE id = ?')
            ->execute([trim($corps['prenom']), trim($corps['nom']), trim($corps['telephone'] ?? ''), $moi['id']]);
        repondre(utilisateurJson([
            'id' => $moi['id'], 'prenom' => trim($corps['prenom']), 'nom' => trim($corps['nom']),
            'email' => $moi['email'], 'telephone' => trim($corps['telephone'] ?? ''),
        ]));

    // ---------------------------------------------------------------
    case 'deconnexion':
        $moi = utilisateurConnecte();
        // Le jeton est effacé : il ne pourra plus servir
        db()->prepare('UPDATE utilisateur SET jeton = NULL WHERE id = ?')->execute([$moi['id']]);
        repondre(['ok' => true]);

    default:
        erreur('Action inconnue', 404);
}
