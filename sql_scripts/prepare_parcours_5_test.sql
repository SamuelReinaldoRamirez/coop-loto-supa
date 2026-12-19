-- Snapshot the group grids and member credits before Parcours 5 mutates them.

BEGIN;

DO $$
DECLARE
    group_id BIGINT;
    member_id BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    SELECT id INTO member_id
    FROM public."Users"
    WHERE pseudo = 'membreTest';

    IF group_id IS NULL OR member_id IS NULL THEN
        RAISE EXCEPTION 'groupTest ou membreTest est introuvable.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = member_id
          AND "group" = group_id
          AND request_status = 'accepted'
          AND "adminStatus" IS DISTINCT FROM 'accepted'
    ) THEN
        RAISE EXCEPTION
            'membreTest doit être membre simple accepté de groupTest.';
    END IF;

    IF to_regclass('public."Parcours5_Group_grids_Backup"') IS NOT NULL
       OR to_regclass('public."Parcours5_Credits_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Une sauvegarde Parcours 5 existe déjà; exécuter '
            'reset_test_suite.sql avant de recommencer.';
    END IF;
END $$;

CREATE TABLE public."Parcours5_Group_grids_Backup" AS
SELECT *
FROM public."Group_grids"
WHERE "group" = (
    SELECT id
    FROM public."Groups"
    WHERE name = 'groupTest'
);

CREATE TABLE public."Parcours5_Credits_Backup" AS
SELECT u.id, u.credits
FROM public."Users" AS u
WHERE u.pseudo = 'membreTest';

COMMIT;

SELECT 'Préparation Parcours 5 terminée.' AS status;
