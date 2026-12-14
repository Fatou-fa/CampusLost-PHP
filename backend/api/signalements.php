<?php
// =====================================================================
//  signalements.php — signaler une annonce ou une personne
//
//  POST signalements.php   { cible: "annonce" | "personne", cibleId, motif }
//
//  Les signalements sont lus par l'équipe CampusLost (phpMyAdmin) :
//  l'application ne fait qu'en envoyer.
// =====================================================================
require __DIR__ . '/config.php';

$moi = utilisateurConnecte();
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    erreur('Requête non prise en charge', 405);
}
$corps = lireJson();
exiger($corps, ['cible', 'cibleId', 'motif']);
if (!in_array($corps['cible'], ['annonce', 'personne'], true)) {
    erreur('Cible inconnue : « annonce » ou « personne »');
}
db()->prepare('INSERT INTO signalement (cible, cible_id, motif, auteur_id) VALUES (?, ?, ?, ?)')
    ->execute([$corps['cible'], (int) $corps['cibleId'], mb_substr(trim($corps['motif']), 0, 120), $moi['id']]);
repondre(['ok' => true], 201);
