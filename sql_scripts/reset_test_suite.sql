-- Restore the test fixture to the state captured before the first suite run.
-- On the first run, recover legacy per-parcours snapshots and save a suite
-- baseline. Later executions restore that baseline.

BEGIN;

CREATE SCHEMA IF NOT EXISTS test_support;
REVOKE ALL ON SCHEMA test_support FROM PUBLIC;

DO $$
DECLARE
    test_group_id BIGINT;
    user_test_password TEXT;
    admin_global_test_id BIGINT;
    member_test_id BIGINT;
    users_sequence REGCLASS;
    max_user_id BIGINT;
    users_sequence_last BIGINT;
    members_sequence REGCLASS;
    max_member_id BIGINT;
    members_sequence_last BIGINT;
BEGIN
    SELECT g.id
    INTO test_group_id
    FROM public."Groups" AS g
    WHERE g.name = 'groupTest';

    IF test_group_id IS NULL THEN
        RAISE EXCEPTION 'groupTest est introuvable; restauration annulée.';
    END IF;

    DELETE FROM public."Members" AS m
    USING public."Users" AS u
    WHERE m."user" = u.id
      AND u.pseudo = 'userTestCooldownExpired';

    DELETE FROM public."Users"
    WHERE pseudo = 'userTestCooldownExpired';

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

        IF to_regclass('public."Parcours2_Members_Backup"') IS NOT NULL THEN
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
            FROM public."Parcours2_Members_Backup";
        ELSIF to_regclass('public."Parcours2Bis_Members_Backup"') IS NOT NULL THEN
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

    SELECT password
    INTO user_test_password
    FROM public."Users"
    WHERE pseudo = 'userTest';

    IF user_test_password IS NULL OR user_test_password = '' THEN
        RAISE EXCEPTION
            'userTest doit avoir un mot de passe pour créer les comptes '
            'de test manquants.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'adminGlobalTest'
    ) OR NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'membreTest'
    ) THEN
        LOCK TABLE public."Users" IN SHARE ROW EXCLUSIVE MODE;
        SELECT pg_get_serial_sequence('public."Users"', 'id')::regclass
        INTO users_sequence;
        SELECT MAX(id)
        INTO max_user_id
        FROM public."Users";
        SELECT pg_sequence_last_value(users_sequence)
        INTO users_sequence_last;
        PERFORM setval(
            users_sequence,
            GREATEST(
                COALESCE(max_user_id, 1),
                COALESCE(users_sequence_last, 1)
            ),
            TRUE
        );
    END IF;

    INSERT INTO public."Users" (pseudo, password, credits, "isSuperAdmin")
    SELECT 'adminGlobalTest', user_test_password, 0, TRUE
    WHERE NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'adminGlobalTest'
    );

    INSERT INTO public."Users" (pseudo, password, credits, "isSuperAdmin")
    SELECT 'membreTest', user_test_password, 0, FALSE
    WHERE NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'membreTest'
    );

    UPDATE public."Users"
    SET "isSuperAdmin" = TRUE
    WHERE pseudo = 'adminGlobalTest';

    UPDATE public."Users"
    SET "isSuperAdmin" = FALSE
    WHERE pseudo = 'membreTest';

    SELECT id INTO admin_global_test_id
    FROM public."Users"
    WHERE pseudo = 'adminGlobalTest';

    SELECT id INTO member_test_id
    FROM public."Users"
    WHERE pseudo = 'membreTest';

    IF admin_global_test_id IS NULL OR member_test_id IS NULL THEN
        RAISE EXCEPTION
            'Impossible de préparer adminGlobalTest ou membreTest.';
    END IF;

    LOCK TABLE public."Members" IN SHARE ROW EXCLUSIVE MODE;
    SELECT pg_get_serial_sequence('public."Members"', 'id')::regclass
    INTO members_sequence;
    SELECT MAX(id)
    INTO max_member_id
    FROM public."Members";
    SELECT pg_sequence_last_value(members_sequence)
    INTO members_sequence_last;
    PERFORM setval(
        members_sequence,
        GREATEST(
            COALESCE(max_member_id, 1),
            COALESCE(members_sequence_last, 1)
        ),
        TRUE
    );

    DELETE FROM public."Members"
    WHERE "group" = test_group_id
      AND "user" IN (admin_global_test_id, member_test_id);

    INSERT INTO public."Members" (
        "user",
        "group",
        total_spent,
        request_status,
        "adminStatus"
    )
    VALUES
        (admin_global_test_id, test_group_id, 0, 'accepted', 'accepted'),
        (member_test_id, test_group_id, 0, 'accepted', NULL);

    INSERT INTO test_support.suite_baseline_credits (id, credits)
    SELECT u.id, u.credits
    FROM public."Users" AS u
    WHERE u.pseudo IN ('adminGlobalTest', 'membreTest')
      AND NOT EXISTS (
          SELECT 1
          FROM test_support.suite_baseline_credits AS baseline
          WHERE baseline.id = u.id
      );

    DROP TABLE IF EXISTS public."Parcours1_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours1_Missing_User_Backup";
    DROP TABLE IF EXISTS public."Parcours2Bis_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours2_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours3_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours4_Members_Backup";
    DROP TABLE IF EXISTS public."Parcours5_Group_grids_Backup";
    DROP TABLE IF EXISTS public."Parcours5_Credits_Backup";
    DROP TABLE IF EXISTS public."Parcours6_Draws_Backup";
END $$;

COMMIT;

SELECT 'État de référence de la suite restauré.' AS status;
