-- Prépare la phase « refus » après le Parcours 2.
-- Sauvegarde l'adhésion acceptée de userTest pour la restaurer ensuite.

BEGIN;

DO $$
DECLARE
    test_group_id BIGINT;
    user_test_id BIGINT;
BEGIN
    SELECT id INTO test_group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    SELECT id INTO user_test_id
    FROM public."Users"
    WHERE pseudo = 'userTest';

    IF test_group_id IS NULL OR user_test_id IS NULL THEN
        RAISE EXCEPTION 'groupTest ou userTest est introuvable.';
    END IF;

    IF to_regclass('public."Parcours3_Members_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Parcours3_Members_Backup existe déjà; exécuter le reset de la suite.';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM public."Members"
        WHERE "user" = user_test_id
          AND "group" = test_group_id
          AND request_status = 'accepted'
    ) <> 1 THEN
        RAISE EXCEPTION
            'Le Parcours 3 attend l’adhésion acceptée de userTest '
            'laissée par le Parcours 2.';
    END IF;
END $$;

CREATE TABLE public."Parcours3_Members_Backup" AS
SELECT m.*
FROM public."Members" AS m
JOIN public."Users" AS u ON u.id = m."user"
JOIN public."Groups" AS g ON g.id = m."group"
WHERE u.pseudo = 'userTest'
  AND g.name = 'groupTest';

DELETE FROM public."Members" AS m
USING public."Users" AS u, public."Groups" AS g
WHERE m."user" = u.id
  AND m."group" = g.id
  AND u.pseudo = 'userTest'
  AND g.name = 'groupTest';

COMMIT;

SELECT 'Préparation Parcours 3 (refus) terminée.' AS status;
