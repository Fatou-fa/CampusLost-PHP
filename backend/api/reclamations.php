<?php
// =====================================================================
//  reclamations.php — demandes « cet objet est à moi »
//
//  GET  reclamations.php                         → mes demandes (envoyées et reçues)
//  POST reclamations.php                         → envoyer  { annonceId, message, detail }
//  POST reclamations.php?id=7&action=accepter    → accepter (propriétaire de l'annonce)
//  POST reclamations.php?id=7&action=refuser     → refuser  (propriétaire de l'annonce)
//
//  Le détail secret n'est jamais envoyé aux autres étudiants : la requête
//  GET ne retourne que les demandes où je suis demandeur ou propriétaire.
// =====================================================================
require __DIR__ . '/config.php';

$moi     = utilisateurConnecte();
$methode = $_SERVER['REQUEST_METHOD'];
$id      = isset($_GET['id']) ? (int) $_GET['id'] : null;
$action  = $_GET['action'] ?? '';
$corps   = lireJson();

function reclamationJson(array $r): array
{
    return [
        'id'                 => (string) $r['id'],
        'message'            => $r['message'],
        'detail'             => $r['detail'],
        'statut'             => $r['statut'],
        'annonceId'          => (string) $r['annonce_id'],
        'annonceTitre'       => $r['annonce_titre'],
        'proprietaireId'     => (string) $r['proprietaire_id'],
        'demandeurId'        => (string) $r['demandeur_id'],
        'demandeurNom'       => nomCourt($r['prenom'], $r['nom']),
        'demandeurTelephone' => $r['telephone'],
        'date'               => iso($r['cree_le']),
    ];
}

const SQL_RECLAMATIONS = '
    SELECT r.*, a.titre AS annonce_titre, a.utilisateur_id AS proprietaire_id,
           u.prenom, u.nom, u.telephone
    FROM reclamation r
    JOIN annonce a     ON a.id = r.annonce_id
    JOIN utilisateur u ON u.id = r.demandeur_id';

/** Lit une demande et vérifie que je suis le propriétaire de l'annonce. */
function reclamationRecue(int $id, array $moi): array
{
    $req = db()->prepare(SQL_RECLAMATIONS . ' WHERE r.id = ?');
    $req->execute([$id]);
    $r = $req->fetch();
    if (!$r) {
        erreur('Demande introuvable', 404);
    }
    if ((int) $r['proprietaire_id'] !== (int) $moi['id']) {
        erreur('Seul l\'auteur de l\'annonce peut répondre', 403);
    }
    return $r;
}

// ---------------------------------------------------------------------
if ($methode === 'GET') {
    $req = db()->prepare(SQL_RECLAMATIONS . ' WHERE r.demandeur_id = ? OR a.utilisateur_id = ? ORDER BY r.cree_le');
    $req->execute([$moi['id'], $moi['id']]);
    repondre(array_map('reclamationJson', $req->fetchAll()));
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id === null) {
    exiger($corps, ['annonceId', 'detail']);
    $req = db()->prepare('SELECT utilisateur_id, type, statut FROM annonce WHERE id = ?');
    $req->execute([(int) $corps['annonceId']]);
    $annonce = $req->fetch();
    if (!$annonce || $annonce['type'] !== 'trouve' || $annonce['statut'] !== 'active') {
        erreur('Cette annonce ne peut pas être réclamée');
    }
    if ((int) $annonce['utilisateur_id'] === (int) $moi['id']) {
        erreur('Vous ne pouvez pas réclamer votre propre annonce');
    }
    db()->prepare('INSERT INTO reclamation (annonce_id, demandeur_id, message, detail) VALUES (?, ?, ?, ?)')
        ->execute([(int) $corps['annonceId'], $moi['id'], trim($corps['message'] ?? ''), trim($corps['detail'])]);
    repondre(['id' => db()->lastInsertId()], 201);
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id !== null && $action === 'accepter') {
    $r = reclamationRecue($id, $moi);
    // Transaction : les trois mises à jour réussissent ensemble, ou aucune
    db()->beginTransaction();
    try {
        db()->prepare("UPDATE reclamation SET statut = 'acceptee' WHERE id = ?")->execute([$id]);
        // Un seul propriétaire : les autres demandes en attente sont refusées
        db()->prepare("UPDATE reclamation SET statut = 'refusee'
                       WHERE annonce_id = ? AND id <> ? AND statut = 'en_attente'")
            ->execute([$r['annonce_id'], $id]);
        db()->prepare("UPDATE annonce SET statut = 'restitue' WHERE id = ?")->execute([$r['annonce_id']]);
        db()->commit();
    } catch (Throwable $e) {
        db()->rollBack();
        erreur('Impossible d\'accepter la demande', 500);
    }
    repondre(['ok' => true]);
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id !== null && $action === 'refuser') {
    reclamationRecue($id, $moi);
    db()->prepare("UPDATE reclamation SET statut = 'refusee' WHERE id = ?")->execute([$id]);
    repondre(['ok' => true]);
}

erreur('Requête non prise en charge', 405);
