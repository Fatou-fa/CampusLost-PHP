<?php
// =====================================================================
//  conversations.php — messagerie entre étudiants
//
//  GET  conversations.php                         → mes conversations, avec leurs messages
//  POST conversations.php                         → ouvrir  { annonceId, visiteurId? } → { id }
//  POST conversations.php?id=3&action=message     → envoyer { texte }
//  POST conversations.php?id=3&action=lu          → marquer comme lus les messages reçus
//  POST conversations.php?id=3&action=bloquer     → bloquer
//  POST conversations.php?id=3&action=debloquer   → débloquer
//
//  Les numéros de téléphone sont envoyés à l'application pour le bouton
//  « Appeler », mais ne sont jamais affichés à l'écran.
// =====================================================================
require __DIR__ . '/config.php';

$moi     = utilisateurConnecte();
$methode = $_SERVER['REQUEST_METHOD'];
$id      = isset($_GET['id']) ? (int) $_GET['id'] : null;
$action  = $_GET['action'] ?? '';
$corps   = lireJson();

const SQL_CONVERSATIONS = '
    SELECT c.*, a.titre AS annonce_titre, a.photo_url AS annonce_photo,
           p.id AS proprietaire_id, p.prenom AS p_prenom, p.nom AS p_nom, p.telephone AS p_tel,
           v.prenom AS v_prenom, v.nom AS v_nom, v.telephone AS v_tel
    FROM conversation c
    JOIN annonce a     ON a.id = c.annonce_id
    JOIN utilisateur p ON p.id = a.utilisateur_id
    JOIN utilisateur v ON v.id = c.visiteur_id';

/** Lit une conversation et vérifie que j'y participe. */
function maConversation(int $id, array $moi): array
{
    $req = db()->prepare(SQL_CONVERSATIONS . ' WHERE c.id = ?');
    $req->execute([$id]);
    $c = $req->fetch();
    if (!$c || !in_array((int) $moi['id'], [(int) $c['proprietaire_id'], (int) $c['visiteur_id']], true)) {
        erreur('Conversation introuvable', 404);
    }
    return $c;
}

// ---------------------------------------------------------------------
if ($methode === 'GET') {
    $req = db()->prepare(SQL_CONVERSATIONS . ' WHERE a.utilisateur_id = ? OR c.visiteur_id = ?');
    $req->execute([$moi['id'], $moi['id']]);
    $conversations = $req->fetchAll();

    // Tous les messages de ces conversations, en une seule requête
    $messages = [];
    if ($conversations) {
        $ids = array_column($conversations, 'id');
        $marques = implode(',', array_fill(0, count($ids), '?')); // ?,?,?
        $reqM = db()->prepare("SELECT * FROM message WHERE conversation_id IN ($marques) ORDER BY cree_le, id");
        $reqM->execute($ids);
        foreach ($reqM->fetchAll() as $m) {
            $messages[$m['conversation_id']][] = [
                'id'       => (string) $m['id'],
                'auteurId' => (string) $m['auteur_id'],
                'texte'    => $m['texte'],
                'heure'    => iso($m['cree_le']),
                'lu'       => (bool) $m['lu'],
            ];
        }
    }

    repondre(array_map(fn ($c) => [
        'id'                    => (string) $c['id'],
        'annonceId'             => (string) $c['annonce_id'],
        'annonceTitre'          => $c['annonce_titre'],
        'annoncePhoto'          => $c['annonce_photo'],
        'proprietaireId'        => (string) $c['proprietaire_id'],
        'proprietaireNom'       => nomCourt($c['p_prenom'], $c['p_nom']),
        'proprietaireTelephone' => $c['p_tel'],
        'visiteurId'            => (string) $c['visiteur_id'],
        'visiteurNom'           => nomCourt($c['v_prenom'], $c['v_nom']),
        'visiteurTelephone'     => $c['v_tel'],
        'bloqueePar'            => $c['bloquee_par'] === null ? null : (string) $c['bloquee_par'],
        'messages'              => $messages[$c['id']] ?? [],
    ], $conversations));
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id === null) {
    exiger($corps, ['annonceId']);
    $req = db()->prepare('SELECT utilisateur_id FROM annonce WHERE id = ?');
    $req->execute([(int) $corps['annonceId']]);
    $annonce = $req->fetch();
    if (!$annonce) {
        erreur('Annonce introuvable', 404);
    }
    // Je ne suis pas l'auteur : c'est moi le visiteur.
    // Je suis l'auteur : j'écris à la personne indiquée (visiteurId).
    $visiteur = (int) $annonce['utilisateur_id'] === (int) $moi['id']
        ? (int) ($corps['visiteurId'] ?? 0)
        : (int) $moi['id'];
    if ($visiteur === 0) {
        erreur('Destinataire inconnu');
    }
    // INSERT IGNORE : si la conversation existe déjà, on ne la recrée pas
    db()->prepare('INSERT IGNORE INTO conversation (annonce_id, visiteur_id) VALUES (?, ?)')
        ->execute([(int) $corps['annonceId'], $visiteur]);
    $req = db()->prepare('SELECT id FROM conversation WHERE annonce_id = ? AND visiteur_id = ?');
    $req->execute([(int) $corps['annonceId'], $visiteur]);
    repondre(['id' => (string) $req->fetchColumn()]);
}

// ---------------------------------------------------------------------
if ($methode === 'POST' && $id !== null) {
    $c = maConversation($id, $moi);

    switch ($action) {
        case 'message':
            exiger($corps, ['texte']);
            if ($c['bloquee_par'] !== null) {
                erreur('Cette conversation est bloquée', 403);
            }
            db()->prepare('INSERT INTO message (conversation_id, auteur_id, texte) VALUES (?, ?, ?)')
                ->execute([$id, $moi['id'], trim($corps['texte'])]);
            repondre(['ok' => true], 201);

        case 'lu':
            db()->prepare('UPDATE message SET lu = 1 WHERE conversation_id = ? AND auteur_id <> ?')
                ->execute([$id, $moi['id']]);
            repondre(['ok' => true]);

        case 'bloquer':
            db()->prepare('UPDATE conversation SET bloquee_par = ? WHERE id = ?')->execute([$moi['id'], $id]);
            repondre(['ok' => true]);

        case 'debloquer':
            db()->prepare('UPDATE conversation SET bloquee_par = NULL WHERE id = ?')->execute([$id]);
            repondre(['ok' => true]);
    }
}

erreur('Requête non prise en charge', 405);
