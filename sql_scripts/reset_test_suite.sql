-- Restore the test fixture to the state captured before the first suite run.
-- On the first run, recover legacy per-parcours snapshots and save a suite
-- baseline. Later executions restore that baseline.

BEGIN;

CREATE SCHEMA IF NOT EXISTS test_support;
REVOKE ALL ON SCHEMA test_support FROM PUBLIC;

DO $$
DECLARE
    test_group_id BIGINT;
BEGIN
    SELECT g.id
    INTO test_group_id
    FROM public."Groups" AS g
    WHERE g.name = 'groupTest';

    IF test_group_id IS NULL THEN
        RAISE EXCEPTION 'groupTest est introuvable; restauration annulée.';
    END IF;

    IF to_regclass('test_support.suite_baseline_members') IS NOT NULL THEN
        IF to_regclass('test_support.suite_baseline_group_grids') IS NULL
           OR to_regclass('test_support.suite_baseline_credits') IS NULL
           OR to_regclass('test_support.suite_baseline_missing_user') IS NULL THEN
            RAISE EXCEPTION
                'Sauvegarde globale incomplète dans test_support; '
                'aucune donnée ne sera modifiée.';
        END IF;

        DELETE FROM public."Members" AS m
        USING public."Users" AS u
        WHERE m."user" = u.id
          AND u.pseudo IN (
              'userTest',
              'userInexistantTest',
              'adminGlobalExterneTest',
              'adminGlobalMembreTest',
              'adminGroupeTest',
              'adminGlobalTest',
              'membreTest'
          );

        DELETE FROM public."Group_grids"
        WHERE "group" = test_group_id;

        DELETE FROM public."Users"
        WHERE pseudo = 'userInexistantTest';

        INSERT INTO public."Users"
        SELECT *
        FROM test_support.suite_baseline_missing_user;

        INSERT INTO public."Members"
        SELECT *
        FROM test_support.suite_baseline_members;

        INSERT INTO public."Group_grids"
        SELECT *
        FROM test_support.suite_baseline_group_grids;

        UPDATE public."Users" AS u
        SET credits = baseline.credits
        FROM test_support.suite_baseline_credits AS baseline
        WHERE u.id = baseline.id;
    ELSE
        -- Recover interrupted runs made before suite-wide snapshots existed.
        IF to_regclass('public."Parcours4_Members_Backup"') IS NOT NULL THEN
            DELETE FROM public."Members" AS m
            USING public."Users" AS u
            WHERE m."user" = u.id
              AND m."group" = test_group_id
              AND u.pseudo IN (
                  'adminGlobalTest',
                  'adminGroupeTest',
                  'membreTest',
                  'userTest'
              );

            INSERT INTO public."Members"
            SELECT *
            FROM public."Parcours4_Members_Backup";
        END IF;

        IF to_regclass('public."Parcours3_Members_Backup"') IS NOT NULL THEN
            DELETE FROM public."Members" AS m
            USING public."Users" AS u
            WHERE m."user" = u.id
              AND m."group" = test_group_id
              AND u.pseudo = 'userTest';

            INSERT INTO public."Members"
            SELECT *
            FROM public."Parcours3_Members_Backup";
        END IF;

        IF to_regclass('public."Parcours2Bis_Members_Backup"') IS NOT NULL THEN
            DELETE FROM public."Members" AS m
            USING public."Users" AS u
            WHERE m."user" = u.id
              AND m."group" = test_group_id
              AND u.pseudo IN (
                  'userTest',
                  'adminGlobalExterneTest',
                  'adminGlobalMembreTest',
                  'adminGroupeTest'
              );

            INSERT INTO public."Members"
            SELECT *
            FROM public."Parcours2Bis_Members_Backup";
        END IF;

        CREATE TABLE test_support.suite_baseline_members AS
        SELECT m.*
        FROM public."Members" AS m
        JOIN public."Users" AS u ON u.id = m."user"
        WHERE u.pseudo IN (
            'userTest',
            'userInexistantTest',
            'adminGlobalExterneTest',
            'adminGlobalMembreTest',
            'adminGroupeTest',
            'adminGlobalTest',
            'membreTest'
        );

        CREATE TABLE test_support.suite_baseline_group_grids AS
        SELECT gg.*
        FROM public."Group_grids" AS gg
        WHERE gg."group" = test_group_id;

        CREATE TABLE test_support.suite_baseline_credits AS
        SELECT u.id, u.credits
        FROM public."Users" AS u
        WHERE u.pseudo IN (
            'userTest',
            'userInexistantTest',
            'adminGlobalExterneTest',
            'adminGlobalMembreTest',
            'adminGroupeTest',
            'adminGlobalTest',
            'membreTest'
        );

        CREATE TABLE test_support.suite_baseline_missing_user AS
        SELECT *
        FROM public."Users"
        WHERE pseudo = 'userInexistantTest';
    END IF;

    DROP TABLE IF EXISTS public."Parcours2Bis_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours3_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours4_Members_Backup";
END $$;

COMMIT;

SELECT 'État de référence de la suite restauré.' AS status;
