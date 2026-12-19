-- Prépare le refus de userTest et le refus expiré du compte temporaire.
-- Ce script est exécutable après le Parcours 2 ou seul après un reset.

BEGIN;

DO $$
DECLARE
    test_group_id BIGINT;
    user_test_id BIGINT;
    expired_user_id BIGINT;
    global_member_test_id BIGINT;
    membership_count INTEGER;
    accepted_count INTEGER;
    expired_member_id BIGINT;
    user_id_sequence REGCLASS;
    max_user_id BIGINT;
    sequence_last_value BIGINT;
BEGIN
    SELECT id INTO test_group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    SELECT id INTO user_test_id
    FROM public."Users"
    WHERE pseudo = 'userTest';

    SELECT id INTO global_member_test_id
    FROM public."Users"
    WHERE pseudo = 'adminGlobalMembreTest';

    IF test_group_id IS NULL
       OR user_test_id IS NULL
       OR global_member_test_id IS NULL THEN
        RAISE EXCEPTION
            'groupTest, userTest ou adminGlobalMembreTest est introuvable.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = global_member_test_id
          AND "group" = test_group_id
          AND request_status = 'accepted'
    ) THEN
        RAISE EXCEPTION
            'adminGlobalMembreTest doit être membre accepté de groupTest.';
    END IF;

    IF to_regclass('public."Parcours3_Members_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Sauvegarde Parcours 3 déjà présente; exécuter le script post-test '
            'ou reset_test_suite.sql avant de recommencer.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'userTestCooldownExpired'
    ) THEN
        RAISE EXCEPTION
            'Le compte temporaire existe déjà; exécuter reset_test_suite.sql '
            'pour nettoyer un essai interrompu.';
    END IF;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE request_status = 'accepted')
    INTO membership_count, accepted_count
    FROM public."Members"
    WHERE "user" = user_test_id
      AND "group" = test_group_id;

    IF membership_count > 1 OR accepted_count <> membership_count THEN
        RAISE EXCEPTION
            'userTest doit n’avoir aucune ligne dans groupTest ou exactement '
            'une adhésion acceptée laissée par le Parcours 2.';
    END IF;

    CREATE TABLE public."Parcours3_Members_Backup" AS
    SELECT m.*
    FROM public."Members" AS m
    WHERE m."user" = user_test_id
      AND m."group" = test_group_id;

    DELETE FROM public."Members"
    WHERE "user" = user_test_id
      AND "group" = test_group_id;

    LOCK TABLE public."Users" IN SHARE ROW EXCLUSIVE MODE;
    SELECT pg_get_serial_sequence('public."Users"', 'id')::regclass
    INTO user_id_sequence;
    SELECT MAX(id)
    INTO max_user_id
    FROM public."Users";
    SELECT pg_sequence_last_value(user_id_sequence)
    INTO sequence_last_value;
    PERFORM setval(
        user_id_sequence,
        GREATEST(
            COALESCE(max_user_id, 1),
            COALESCE(sequence_last_value, 1)
        ),
        TRUE
    );

    INSERT INTO public."Users" (pseudo, password, "isSuperAdmin")
    SELECT 'userTestCooldownExpired', password, FALSE
    FROM public."Users"
    WHERE id = user_test_id
    RETURNING id INTO expired_user_id;

    IF expired_user_id IS NULL THEN
        RAISE EXCEPTION
            'Impossible de créer le compte temporaire du Parcours 3.';
    END IF;

    INSERT INTO public."Members" (
        "user",
        "group",
        total_spent,
        request_status,
        "adminStatus",
        created_at,
        updated_at
    )
    VALUES (
        expired_user_id,
        test_group_id,
        0,
        'rejected',
        NULL,
        NOW() - INTERVAL '25 hours',
        NOW() - INTERVAL '25 hours'
    )
    RETURNING id INTO expired_member_id;

    IF expired_member_id IS NULL THEN
        RAISE EXCEPTION
            'Impossible de créer le refus expiré du compte temporaire.';
    END IF;
END $$;

COMMIT;

SELECT 'Préparation Parcours 3 terminée.' AS status;
