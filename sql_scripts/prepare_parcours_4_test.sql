-- Préparation Parcours 4.
-- Cette sauvegarde permet de restaurer les adhésions et rôles de groupe
-- modifiés par le test. Exécuter post_parcours_4_test.sql après le test.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours4_Members_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Parcours4_Members_Backup existe déjà; exécuter '
            'reset_test_suite.sql avant de recommencer.';
    END IF;
END $$;

CREATE TABLE public."Parcours4_Members_Backup" AS
SELECT m.*
FROM public."Members" AS m
JOIN public."Users" AS u ON u.id = m."user"
JOIN public."Groups" AS g ON g.id = m."group"
WHERE g.name = 'groupTest'
  AND u.pseudo IN (
      'adminGlobalTest',
      'adminGroupeTest',
      'membreTest',
      'userTest'
  );

DO $$
DECLARE
    group_id BIGINT;
    user_test_id BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    IF group_id IS NULL THEN
        RAISE EXCEPTION 'groupTest est introuvable.';
    END IF;

    SELECT id INTO user_test_id
    FROM public."Users"
    WHERE pseudo = 'userTest';

    IF user_test_id IS NULL THEN
        RAISE EXCEPTION 'userTest est introuvable.';
    END IF;

    IF (
        SELECT COUNT(DISTINCT pseudo)
        FROM public."Users"
        WHERE pseudo IN (
            'adminGlobalTest',
            'adminGroupeTest',
            'membreTest',
            'userTest'
        )
    ) <> 4 THEN
        RAISE EXCEPTION 'Un ou plusieurs comptes du Parcours 4 sont absents.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = user_test_id
          AND "group" = group_id
          AND request_status = 'accepted'
          AND "adminStatus" IS DISTINCT FROM 'accepted'
          AND "adminStatus" IS DISTINCT FROM 'pending'
    ) THEN
        DELETE FROM public."Members"
        WHERE "user" = user_test_id
          AND "group" = group_id;

        INSERT INTO public."Members" (
            "user",
            "group",
            total_spent,
            request_status,
            "adminStatus"
        )
        VALUES (
            user_test_id,
            group_id,
            0,
            'accepted',
            NULL
        );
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

COMMIT;

SELECT 'Préparation Parcours 4 terminée; sauvegarde à restaurer après le test.'
    AS status;
