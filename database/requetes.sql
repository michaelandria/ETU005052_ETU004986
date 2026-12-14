-- ============================================================
--  Requêtes SQL du TP (identiques à celles utilisées par l'application)
-- ============================================================

-- 1. Liste par jour des motos et du livreur, avec km / recette / carburant
SELECT date(t.date_debut)              AS jour,
       m.immatriculation               AS moto,
       l.nom                           AS livreur,
       SUM(tr.distance_km)             AS km,
       SUM(t.recette)                  AS recette,
       SUM(t.carburant)                AS carburant
FROM tournees t
JOIN motos    m  ON m.id  = t.moto_id
JOIN livreurs l  ON l.id  = t.livreur_id
JOIN trajets  tr ON tr.id = t.trajet_id
GROUP BY jour, m.id, l.id
ORDER BY jour DESC, m.immatriculation;

-- 2. Total du bénéfice par moto (bénéfice = recette - carburant)
SELECT m.immatriculation AS moto,
       COALESCE(SUM(t.recette), 0)                      AS recette,
       COALESCE(SUM(t.carburant), 0)                    AS carburant,
       COALESCE(SUM(t.recette - t.carburant), 0)        AS benefice
FROM motos m
LEFT JOIN tournees t ON t.moto_id = m.id
GROUP BY m.id
ORDER BY benefice DESC;

-- 3. Total du bénéfice par jour
SELECT date(date_debut)        AS jour,
       SUM(recette)            AS recette,
       SUM(carburant)          AS carburant,
       SUM(recette - carburant) AS benefice
FROM tournees
GROUP BY jour
ORDER BY jour DESC;

-- 4. Tournées les plus rentables par jour (top 3 par jour, ex-aequo inclus)
SELECT * FROM (
    SELECT date(t.date_debut) AS jour,
           t.id               AS tournee,
           m.immatriculation  AS moto,
           l.nom              AS livreur,
           d.nom              AS depot,
           z.nom              AS zone,
           t.recette, t.carburant,
           t.recette - t.carburant AS benefice,
           RANK() OVER (PARTITION BY date(t.date_debut)
                        ORDER BY t.recette - t.carburant DESC) AS rang
    FROM tournees t
    JOIN motos    m  ON m.id  = t.moto_id
    JOIN livreurs l  ON l.id  = t.livreur_id
    JOIN trajets  tr ON tr.id = t.trajet_id
    JOIN depots   d  ON d.id  = tr.depot_id
    JOIN zones    z  ON z.id  = tr.zone_id
)
WHERE rang <= 3
ORDER BY jour DESC, rang, tournee;

-- 5. Motos disponibles à une date donnée (:date = 'YYYY-MM-DD')
SELECT m.id, m.immatriculation, m.modele
FROM motos m
WHERE NOT EXISTS (
    SELECT 1 FROM pannes p
    WHERE p.moto_id = m.id
      AND p.date_debut <= :date
      AND COALESCE(p.date_fin, '9999-12-31') >= :date
)
ORDER BY m.immatriculation;

-- 6. Taux de pannes d'un mois (:debut = '2026-12-01', :fin = '2026-12-31')
--    jours de panne = jours de chevauchement entre la panne et le mois
--    taux = jours de panne / 25 jours ouvrés * 100
SELECT m.immatriculation AS moto,
       COALESCE(SUM(MAX(0,
           julianday(MIN(COALESCE(p.date_fin, :fin), :fin))
         - julianday(MAX(p.date_debut, :debut)) + 1)), 0)           AS jours_panne,
       ROUND(COALESCE(SUM(MAX(0,
           julianday(MIN(COALESCE(p.date_fin, :fin), :fin))
         - julianday(MAX(p.date_debut, :debut)) + 1)), 0) * 100.0 / 25, 1) AS taux_panne
FROM motos m
LEFT JOIN pannes p
       ON p.moto_id = m.id
      AND p.date_debut <= :fin
      AND COALESCE(p.date_fin, '9999-12-31') >= :debut
GROUP BY m.id
ORDER BY m.immatriculation;

-- 7. Salaire journalier de chaque livreur
--    versement du jour = somme des recettes de la moto ce jour-là
--    minimum et pourcentages = valeurs EN VIGUEUR le jour concerné (historique)
WITH v AS (
    SELECT date(t.date_debut) AS jour, t.moto_id, t.livreur_id,
           SUM(t.recette) AS versement
    FROM tournees t
    GROUP BY jour, t.moto_id, t.livreur_id
),
p AS (
    SELECT v.*,
      COALESCE((SELECT vm.montant FROM versements_minimum vm
                WHERE vm.moto_id = v.moto_id AND vm.date_effet <= v.jour
                ORDER BY vm.date_effet DESC LIMIT 1), 0) AS versement_min,
      (SELECT c.taux_haut FROM config_salaire c
        WHERE c.date_effet <= v.jour ORDER BY c.date_effet DESC LIMIT 1) AS taux_haut,
      (SELECT c.taux_bas  FROM config_salaire c
        WHERE c.date_effet <= v.jour ORDER BY c.date_effet DESC LIMIT 1) AS taux_bas
    FROM v
)
SELECT p.jour,
       l.nom             AS livreur,
       m.immatriculation AS moto,
       p.versement,
       p.versement_min,
       CASE WHEN p.versement >= p.versement_min THEN p.taux_haut ELSE p.taux_bas END AS taux,
       ROUND(p.versement * CASE WHEN p.versement >= p.versement_min
                                THEN p.taux_haut ELSE p.taux_bas END / 100.0) AS salaire
FROM p
JOIN livreurs l ON l.id = p.livreur_id
JOIN motos    m ON m.id = p.moto_id
ORDER BY p.jour DESC, l.nom;
