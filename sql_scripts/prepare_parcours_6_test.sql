-- Préconditions non destructives Parcours 6.
-- Les tirages ne sont ni supprimés ni modifiés par le test actuel.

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
        FROM public."Users"
        WHERE pseudo = 'adminGlobalTest'
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION 'adminGlobalTest doit être super-administrateur.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = member_id
          AND "group" = group_id
          AND request_status = 'accepted'
    ) THEN
        RAISE EXCEPTION
            'membreTest doit être membre accepté de groupTest.';
    END IF;

    IF to_regclass('public."Parcours6_Draws_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Une sauvegarde Parcours 6 existe déjà; exécuter '
            'reset_test_suite.sql avant de recommencer.';
    END IF;
END $$;

CREATE TABLE public."Parcours6_Draws_Backup" AS
SELECT *
FROM public."Draws";

COMMIT;

SELECT 'Préparation Parcours 6 terminée.' AS status;
