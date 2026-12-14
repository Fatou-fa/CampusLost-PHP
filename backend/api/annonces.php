<?php
// =====================================================================
//  annonces.php — objets perdus et trouvés
//
//  GET    annonces.php                          → toutes les annonces
//  POST   annonces.php                          → publier   { titre, description, type, date, categorie, lieu, photo }
//  PUT    annonces.php?id=12                    → modifier  { titre, description, date, categorie, lieu, photo }
//  POST   annonces.php?id=12&action=restituer   → l'objet a été rendu
//  DELETE annonces.php?id=12                    → supprimer
//
//  Toutes les routes demandent le jeton. Seul l'auteur modifie, rend ou
//  supprime son annonce.
// =====================================================================
require __DIR__ . '/config.php';

$moi     = utilisateurConnecte();
$methode = $_SERVER['REQUEST_METHOD'];
$id      = isset($_GET['id']) ? (int) $_GET['id'] : null;
$corps   = lireJson();

/** Lit une annonce et vérifie que l'utilisateur connecté en est l'auteur. */
function annonceDeLAuteur(int $id, array $moi): array
{
    $req = db()->prepare('SELECT * FROM annonce WHERE id = ?');
    $req->execute([$id]);
    $annonce = $req->fetch();
    if (!$annonce) {
        erreur('Annonce introuvable', 404);
    }
    if ((int) $annonce['utilisateur_id'] !== (int) $moi['id']) {
        erreur('Seul l\'auteur peut modifier cette annonce', 403);
    }
    return $annonce;
}

// ---------------------------------------------------------------------
if ($methode === 'GET') {
    $lignes = db()->query(SQL_ANNONCES . ' ORDER BY a.cree_le DESC')->fetchAll();
    repondre(array_map('annonceJson', $lignes));
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id === null) {
    exiger($corps, ['titre', 'description', 'type', 'date', 'categorie', 'lieu']);
    if (!in_array($corps['type'], ['perdu', 'trouve'], true)) {
        erreur('Type inconnu : « perdu » ou « trouve »');
    }
    db()->prepare('INSERT INTO annonce (titre, description, type, photo_url, date_objet, categorie, lieu, utilisateur_id)
                   VALUES (?, ?, ?, ?, ?, ?, ?, ?)')
        ->execute([
            trim($corps['titre']), trim($corps['description']), $corps['type'],
            enregistrerPhoto($corps['photo'] ?? null),
            trim($corps['date']), $corps['categorie'], trim($corps['lieu']), $moi['id'],
        ]);
    $req = db()->prepare(SQL_ANNONCES . ' WHERE a.id = ?');
    $req->execute([db()->lastInsertId()]);
    repondre(annonceJson($req->fetch()), 201);
}

// ---------------------------------------------------------------------
if ($methode === 'PUT' && $id !== null) {
    annonceDeLAuteur($id, $moi);
    exiger($corps, ['titre', 'description', 'date', 'categorie', 'lieu']);
    db()->prepare('UPDATE annonce SET titre = ?, description = ?, photo_url = ?, date_objet = ?, categorie = ?, lieu = ?
                   WHERE id = ?')
        ->execute([
            trim($corps['titre']), trim($corps['description']), enregistrerPhoto($corps['photo'] ?? null),
            trim($corps['date']), $corps['categorie'], trim($corps['lieu']), $id,
        ]);
    repondre(['ok' => true]);
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id !== null && ($_GET['action'] ?? '') === 'restituer') {
    annonceDeLAuteur($id, $moi);
    db()->prepare("UPDATE annonce SET statut = 'restitue' WHERE id = ?")->execute([$id]);
    repondre(['ok' => true]);
}

// ---------------------------------------------------------------------
if ($methode === 'DELETE' && $id !== null) {
    $annonce = annonceDeLAuteur($id, $moi);
    // Les demandes et conversations liées partent avec (ON DELETE CASCADE)
    db()->prepare('DELETE FROM annonce WHERE id = ?')->execute([$id]);
    if ($annonce['photo_url'] && str_starts_with($annonce['photo_url'], 'uploads/')) {
        @unlink(__DIR__ . '/' . $annonce['photo_url']); // on efface aussi la photo
    }
    repondre(['ok' => true]);
}

erreur('Requête non prise en charge', 405);
