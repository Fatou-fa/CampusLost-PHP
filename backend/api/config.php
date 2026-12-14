<?php
// =====================================================================
//  config.php — connexion à MySQL et réglages communs
//  Inclus au début de chaque fichier de l'API : require 'config.php';
// =====================================================================

// ---- Paramètres de la base (à adapter : XAMPP, MAMP, serveur…) ----
const DB_HOTE   = '127.0.0.1';
const DB_PORT   = 8889;          // MAMP utilise souvent 8889
const DB_NOM    = 'campuslost';
const DB_USER   = 'root';
const DB_MDP    = 'root';            // MAMP : 'root'

// Dossier où sont rangées les photos envoyées par l'application
const DOSSIER_PHOTOS = __DIR__ . '/uploads/';

// ---- En-têtes HTTP : on répond toujours en JSON ----
header('Content-Type: application/json; charset=utf-8');
// CORS : autorise les appels depuis la version web de Flutter
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Jeton');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit; // requête de vérification du navigateur : rien d'autre à faire
}

/**
 * Connexion PDO à MySQL (créée une seule fois).
 * PDO + requêtes préparées = protection contre l'injection SQL.
 */
function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $dsn = 'mysql:host=' . DB_HOTE . ';port=' . DB_PORT . ';dbname=' . DB_NOM . ';charset=utf8mb4';
        $pdo = new PDO($dsn, DB_USER, DB_MDP, [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION, // erreur SQL = exception
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,      // lignes en tableaux associatifs
        ]);
    }
    return $pdo;
}

require __DIR__ . '/outils.php';
