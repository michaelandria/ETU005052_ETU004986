-- ============================================================
--  Coopérative de livraison à moto - Antananarivo
--  Schéma SQLite
--  Montants en Ariary (entiers), dates en texte ISO 'YYYY-MM-DD HH:MM:SS'
-- ============================================================
PRAGMA foreign_keys = ON;

CREATE TABLE motos (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    immatriculation TEXT NOT NULL UNIQUE,
    modele          TEXT
);

CREATE TABLE livreurs (
    id  INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL
);

CREATE TABLE depots (
    id  INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL UNIQUE
);

CREATE TABLE zones (
    id  INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL UNIQUE
);

-- Distance connue à l'avance : dépôt de départ + zone de livraison
-- (distance_km = distance totale de la tournée : ALLER + RETOUR)
CREATE TABLE trajets (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    depot_id    INTEGER NOT NULL REFERENCES depots(id),
    zone_id     INTEGER NOT NULL REFERENCES zones(id),
    distance_km REAL    NOT NULL CHECK (distance_km > 0),
    UNIQUE (depot_id, zone_id)
);

-- Une tournée = 1 moto + 1 livreur + 1 trajet (pas de changement en cours de tournée)
CREATE TABLE tournees (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id    INTEGER NOT NULL REFERENCES motos(id),
    livreur_id INTEGER NOT NULL REFERENCES livreurs(id),
    trajet_id  INTEGER NOT NULL REFERENCES trajets(id),
    date_debut TEXT    NOT NULL,
    date_fin   TEXT    NOT NULL,
    recette    INTEGER NOT NULL CHECK (recette  >= 0),   -- frais de livraison encaissés
    carburant  INTEGER NOT NULL CHECK (carburant >= 0),
    CHECK (date_fin > date_debut)
);
CREATE INDEX idx_tournees_debut ON tournees(date_debut);
CREATE INDEX idx_tournees_moto  ON tournees(moto_id);

-- Périodes de panne (date_fin NULL = panne toujours en cours)
CREATE TABLE pannes (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id    INTEGER NOT NULL REFERENCES motos(id),
    date_debut TEXT    NOT NULL,   -- 'YYYY-MM-DD' (jour inclus)
    date_fin   TEXT,               -- 'YYYY-MM-DD' (jour inclus)
    motif      TEXT,
    CHECK (date_fin IS NULL OR date_fin >= date_debut)
);

-- Versement minimum par moto, HISTORISÉ (on n'écrase jamais l'ancienne valeur)
CREATE TABLE versements_minimum (
    id        INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id   INTEGER NOT NULL REFERENCES motos(id),
    montant   INTEGER NOT NULL CHECK (montant >= 0),
    date_effet TEXT   NOT NULL,   -- 'YYYY-MM-DD' : valable à partir de ce jour
    UNIQUE (moto_id, date_effet)
);

-- Pourcentages du salaire, HISTORISÉS (8 % / 25 % modifiables)
CREATE TABLE config_salaire (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    taux_bas   REAL NOT NULL,     -- versement <  minimum  (ex : 8)
    taux_haut  REAL NOT NULL,     -- versement >= minimum  (ex : 25)
    date_effet TEXT NOT NULL UNIQUE
);
