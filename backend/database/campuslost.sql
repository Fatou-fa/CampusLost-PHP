-- =====================================================================
--  CampusLost — base de données MySQL
--  Objets perdus et trouvés sur le campus de l'UGB
--
--  Import : phpMyAdmin > Importer > ce fichier
--       ou : mysql -u root -p < campuslost.sql
-- =====================================================================

-- Les accents du fichier sont en UTF-8
SET NAMES utf8mb4;

DROP DATABASE IF EXISTS campuslost;
CREATE DATABASE campuslost CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE campuslost;

-- ---------------------------------------------------------------------
--  Utilisateur : un étudiant inscrit
--  Le mot de passe est HACHÉ (password_hash), jamais stocké en clair.
--  jeton : clé de session envoyée par l'application à chaque requête.
-- ---------------------------------------------------------------------
CREATE TABLE utilisateur (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  prenom        VARCHAR(60)  NOT NULL,
  nom           VARCHAR(60)  NOT NULL,
  email         VARCHAR(120) NOT NULL UNIQUE,
  telephone     VARCHAR(20)  NOT NULL DEFAULT '',
  mot_de_passe  VARCHAR(255) NOT NULL,
  jeton         CHAR(64)     NULL UNIQUE,
  cree_le       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
--  Annonce : un objet perdu ou trouvé
-- ---------------------------------------------------------------------
CREATE TABLE annonce (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  titre           VARCHAR(100) NOT NULL,
  description     TEXT         NOT NULL,
  type            ENUM('perdu','trouve')     NOT NULL,
  statut          ENUM('active','restitue')  NOT NULL DEFAULT 'active',
  photo_url       VARCHAR(255) NULL,       -- image de l'app (assets/…) ou fichier uploads/…
  date_objet      VARCHAR(30)  NOT NULL,   -- date saisie : « 17/11/2026 »
  categorie       VARCHAR(40)  NOT NULL,
  lieu            VARCHAR(120) NOT NULL,
  utilisateur_id  INT          NOT NULL,   -- l'auteur
  cree_le         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_annonce_auteur FOREIGN KEY (utilisateur_id)
    REFERENCES utilisateur(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
--  Réclamation (« demande ») : « cet objet trouvé est à moi »
--  Supprimer l'annonce supprime ses réclamations (ON DELETE CASCADE).
-- ---------------------------------------------------------------------
CREATE TABLE reclamation (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  annonce_id    INT  NOT NULL,
  demandeur_id  INT  NOT NULL,
  message       TEXT NOT NULL,
  detail        TEXT NOT NULL,             -- détail de preuve, secret
  statut        ENUM('en_attente','acceptee','refusee') NOT NULL DEFAULT 'en_attente',
  cree_le       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_reclamation_annonce   FOREIGN KEY (annonce_id)   REFERENCES annonce(id)     ON DELETE CASCADE,
  CONSTRAINT fk_reclamation_demandeur FOREIGN KEY (demandeur_id) REFERENCES utilisateur(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
--  Conversation : entre l'auteur d'une annonce et un visiteur
--  Une seule conversation par couple (annonce, visiteur).
-- ---------------------------------------------------------------------
CREATE TABLE conversation (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  annonce_id   INT NOT NULL,
  visiteur_id  INT NOT NULL,
  bloquee_par  INT NULL,
  cree_le      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY un_par_visiteur (annonce_id, visiteur_id),
  CONSTRAINT fk_conversation_annonce  FOREIGN KEY (annonce_id)  REFERENCES annonce(id)     ON DELETE CASCADE,
  CONSTRAINT fk_conversation_visiteur FOREIGN KEY (visiteur_id) REFERENCES utilisateur(id) ON DELETE CASCADE,
  CONSTRAINT fk_conversation_bloqueur FOREIGN KEY (bloquee_par) REFERENCES utilisateur(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
--  Message : un message dans une conversation
-- ---------------------------------------------------------------------
CREATE TABLE message (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  conversation_id  INT  NOT NULL,
  auteur_id        INT  NOT NULL,
  texte            TEXT NOT NULL,
  lu               TINYINT(1) NOT NULL DEFAULT 0,
  cree_le          DATETIME   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_message_conversation FOREIGN KEY (conversation_id) REFERENCES conversation(id) ON DELETE CASCADE,
  CONSTRAINT fk_message_auteur       FOREIGN KEY (auteur_id)       REFERENCES utilisateur(id)  ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
--  Signalement : une annonce ou une personne jugée abusive
-- ---------------------------------------------------------------------
CREATE TABLE signalement (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  cible       ENUM('annonce','personne') NOT NULL,
  cible_id    INT          NOT NULL,
  motif       VARCHAR(120) NOT NULL,
  auteur_id   INT          NOT NULL,
  cree_le     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_signalement_auteur FOREIGN KEY (auteur_id) REFERENCES utilisateur(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
--  Données d'exemple
-- =====================================================================

-- Compte de démonstration : demo@ugb.edu.sn / campus123
-- Les 4 autres comptes sont des auteurs d'exemple (mot de passe inutilisable).
INSERT INTO utilisateur (id, prenom, nom, email, telephone, mot_de_passe) VALUES
 (1, 'Étudiant', 'Démo',   'demo@ugb.edu.sn',   '770000000', '$2y$10$0Fzlarw/4tJ7qWtIwCSLEuxhxpuy.RA.M1fZTN12TmUK6ar4S3jsy'),
 (2, 'Awa',      'Ndiaye', 'awa@ugb.edu.sn',    '771234567', '!'),
 (3, 'Moussa',   'Diop',   'moussa@ugb.edu.sn', '781234567', '!'),
 (4, 'Ibrahima', 'Sow',    'ibrahima@ugb.edu.sn','761234567', '!'),
 (5, 'Khady',    'Fall',   'khady@ugb.edu.sn',  '701234567', '!');

INSERT INTO annonce (titre, description, type, photo_url, date_objet, categorie, lieu, utilisateur_id, cree_le) VALUES
 ('Portefeuille marron', 'Portefeuille en cuir marron, trouvé sur les gradins. Contenu à décrire pour le récupérer.',
  'trouve', 'assets/images/objets/portefeuille.png', 'Dimanche', 'Portefeuilles', 'Terrain de sport', 5, NOW() - INTERVAL 4 DAY),
 ('Lunettes de vue', 'Lunettes à monture noire dans un étui gris, laissées près du poste 12.',
  'trouve', 'assets/images/objets/lunettes.png', 'Lundi', 'Lunettes', 'Salle informatique', 3, NOW() - INTERVAL 3 DAY),
 ('Smartphone bleu', 'Smartphone à coque bleue, écran légèrement fissuré en bas à droite.',
  'perdu', 'assets/images/objets/telephone.png', 'Lundi', 'Téléphones', 'Amphithéâtre A', 4, NOW() - INTERVAL 2 DAY),
 ('Trousseau de clés', "Deux clés sur un anneau argenté, dont une dorée. Trouvées sur une table près de l'entrée du Resto U.",
  'trouve', 'assets/images/objets/cles.png', 'Hier, 12 h 30', 'Clés', 'Resto U', 3, NOW() - INTERVAL 1 DAY),
 ("Carte d'étudiant", "Carte d'étudiant UGB au nom d'Awa Ndiaye, oubliée sur une table du 1er étage.",
  'perdu', 'assets/images/objets/carte.png', 'Il y a 2 h', 'Papiers', 'Bibliothèque universitaire', 2, NOW() - INTERVAL 2 HOUR);
