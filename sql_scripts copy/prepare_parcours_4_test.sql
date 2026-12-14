-- Préparation Parcours 4.
-- Cette sauvegarde permet de restaurer les adhésions et rôles de groupe
-- modifiés par le test. Exécuter post_parcours_4_test.sql après le test.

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

    IF to_regclass('public."Parcours4_Members_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Parcours4_Members_Backup existe déjà; restaurer ou renommer '
            'cette sauvegarde avant de recommencer.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo IN (
            'adminGlobalTest',
            'adminGroupeTest',
            'membreTest',
            'userTest'
        )
        GROUP BY 1
        HAVING COUNT(*) = 4
    ) THEN
        RAISE EXCEPTION 'Un ou plusieurs comptes du Parcours 4 sont absents.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'adminGlobalTest'
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION 'adminGlobalTest doit être super-administrateur.';
    END IF;

    IF EXISTS (
        SELECT pseudo
        FROM public."Users"
        WHERE pseudo IN ('adminGroupeTest', 'membreTest', 'userTest')
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION
            'adminGroupeTest, membreTest et userTest doivent être '
            'des comptes non super-administrateurs.';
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

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'membreTest'
          AND m."group" = group_id
          AND m.request_status = 'accepted'
          AND m."adminStatus" IS DISTINCT FROM 'accepted'
          AND m."adminStatus" IS DISTINCT FROM 'pending'
    ) THEN
        RAISE EXCEPTION 'membreTest doit être membre simple accepté.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'adminGlobalTest'
          AND m."group" = group_id
          AND m.request_status = 'accepted'
          AND m."adminStatus" = 'accepted'
    ) THEN
        RAISE EXCEPTION
            'adminGlobalTest doit également être membre administrateur '
            'de groupTest selon le scénario fourni.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members" m
        JOIN public."Users" u ON u.id = m."user"
        WHERE u.pseudo = 'userTest'
          AND m."group" = group_id
          AND m.request_status = 'accepted'
          AND m."adminStatus" IS DISTINCT FROM 'accepted'
          AND m."adminStatus" IS DISTINCT FROM 'pending'
    ) THEN
        RAISE EXCEPTION
            'userTest doit être membre simple accepté, comme à la sortie '
            'du Parcours 2.';
    END IF;
END $$;

CREATE TABLE public."Parcours4_Members_Backup" AS
SELECT m.*
FROM public."Members" m
JOIN public."Users" u ON u.id = m."user"
JOIN public."Groups" g ON g.id = m."group"
WHERE g.name = 'groupTest'
  AND u.pseudo IN (
      'adminGlobalTest',
      'adminGroupeTest',
      'membreTest',
      'userTest'
  );

COMMIT;

SELECT 'Préparation Parcours 4 terminée; sauvegarde à restaurer après le test.'
    AS status;
