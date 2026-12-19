-- Préparation Parcours 2.
-- Fichier : prepare_parcours_2_test.sql.
-- Vérifie les préconditions et sauvegarde les adhésions de groupTest
-- qui doivent rester inchangées. Ce script ne modifie pas les données métier.

BEGIN;

DO $$
DECLARE
    group_id BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    IF group_id IS NULL THEN
        RAISE EXCEPTION 'groupTest est introuvable.';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM public."Users"
        WHERE pseudo IN (
            'userTest',
            'adminGlobalExterneTest',
            'adminGlobalMembreTest',
            'adminGroupeTest'
        )
    ) <> 4 THEN
        RAISE EXCEPTION 'Un ou plusieurs comptes du Parcours 2 sont absents.';
    END IF;

    IF to_regclass('public."Parcours2_Members_Backup"') IS NOT NULL
       OR to_regclass('public."Parcours2Bis_Members_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Une sauvegarde Parcours 2 existe déjà; exécuter le reset '
            'de la suite avant de recommencer.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'userTest'
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION 'userTest ne doit pas être super-administrateur.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'adminGlobalExterneTest'
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION
            'adminGlobalExterneTest doit être super-administrateur.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo IN ('adminGlobalMembreTest', 'adminGroupeTest')
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION
            'adminGlobalMembreTest et adminGroupeTest ne doivent pas '
            'être super-administrateurs.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'userTest'
    ) THEN
        RAISE EXCEPTION
            'userTest doit n’avoir aucune adhésion ni demande avant le test.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'adminGlobalExterneTest'
          AND m."group" = group_id
    ) THEN
        RAISE EXCEPTION
            'adminGlobalExterneTest doit être non-membre de groupTest.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'adminGlobalMembreTest'
          AND m."group" = group_id
          AND m.request_status = 'accepted'
          AND m."adminStatus" IS DISTINCT FROM 'accepted'
          AND m."adminStatus" IS DISTINCT FROM 'pending'
    ) THEN
        RAISE EXCEPTION
            'adminGlobalMembreTest doit être membre simple accepté de groupTest.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'adminGroupeTest'
          AND m."group" = group_id
          AND m.request_status = 'accepted'
          AND m."adminStatus" = 'accepted'
    ) THEN
        RAISE EXCEPTION
            'adminGroupeTest doit être administrateur accepté de groupTest.';
    END IF;
END $$;

CREATE TABLE public."Parcours2_Members_Backup" AS
SELECT m.*
FROM public."Members" m
JOIN public."Users" u ON u.id = m."user"
JOIN public."Groups" g ON g.id = m."group"
WHERE g.name = 'groupTest'
  AND u.pseudo IN (
      'userTest',
      'adminGlobalExterneTest',
      'adminGlobalMembreTest',
      'adminGroupeTest'
  );

COMMIT;

SELECT
    'Préparation Parcours 2 terminée; exécuter post_parcours_2_test.sql après le test.'
    AS status;
