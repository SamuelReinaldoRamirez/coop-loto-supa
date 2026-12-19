-- Restaure l'adhésion userTest sauvegardée avant le Parcours 3.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours3_Members_Backup"') IS NULL THEN
        RAISE EXCEPTION
            'Sauvegarde Parcours 3 absente; exécuter reset_test_suite.sql.';
    END IF;
END $$;

DELETE FROM public."Members" AS m
USING public."Users" AS u, public."Groups" AS g
WHERE m."user" = u.id
  AND m."group" = g.id
  AND u.pseudo = 'userTest'
  AND g.name = 'groupTest';

DELETE FROM public."Members" AS m
USING public."Users" AS u
WHERE m."user" = u.id
  AND u.pseudo = 'userTestCooldownExpired';

DELETE FROM public."Users"
WHERE pseudo = 'userTestCooldownExpired';

INSERT INTO public."Members"
SELECT *
FROM public."Parcours3_Members_Backup";

DROP TABLE public."Parcours3_Members_Backup";

COMMIT;

SELECT 'Restauration Parcours 3 terminée.' AS status;
