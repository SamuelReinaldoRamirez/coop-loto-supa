-- Restauration Parcours 2 BIS.
-- À exécuter après le test, y compris si celui-ci a échoué.
-- Restaure les adhésions de groupTest depuis la sauvegarde de préparation.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours2Bis_Members_Backup"') IS NULL THEN
        RAISE EXCEPTION
            'Sauvegarde introuvable : exécuter prepare_parcours_2_bis_test.sql '
            'avant la restauration.';
    END IF;
END $$;

DELETE FROM public."Members" m
USING public."Users" u, public."Groups" g
WHERE m."user" = u.id
  AND m."group" = g.id
  AND g.name = 'groupTest'
  AND u.pseudo IN (
      'userTest',
      'adminGlobalExterneTest',
      'adminGlobalMembreTest',
      'adminGroupeTest'
  );

INSERT INTO public."Members"
SELECT *
FROM public."Parcours2Bis_Members_Backup";

DO $$
DECLARE
    group_id BIGINT;
    user_test_id BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    SELECT id INTO user_test_id
    FROM public."Users"
    WHERE pseudo = 'userTest';

    IF EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = user_test_id
          AND "group" = group_id
    ) THEN
        RAISE EXCEPTION
            'Restauration échouée : userTest possède encore une ligne Members.';
    END IF;
END $$;

DROP TABLE public."Parcours2Bis_Members_Backup";

COMMIT;

SELECT 'Restauration Parcours 2 BIS terminée.' AS status;
