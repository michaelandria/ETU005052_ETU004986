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

CREATE TABLE pannes (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    moto_id    INTEGER NOT NULL REFERENCES motos(id),
    date_debut TEXT    NOT NULL,   -- 'YYYY-MM-DD' (jour inclus)
    date_fin   TEXT,               -- 'YYYY-MM-DD' (jour inclus)
    motif      TEXT,
    CHECK (date_fin IS NULL OR date_fin >= date_debut)
);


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
