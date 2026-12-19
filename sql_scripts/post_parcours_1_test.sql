-- Restore the rows changed by prepare_parcours_1_test.sql and Parcours 1.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours1_Members_Backup"') IS NULL
       OR to_regclass('public."Parcours1_Missing_User_Backup"') IS NULL THEN
        RAISE EXCEPTION
            'Sauvegarde Parcours 1 absente; exécuter prepare_parcours_1_test.sql.';
    END IF;
END $$;

DELETE FROM public."Members" AS m
USING public."Users" AS u
WHERE m."user" = u.id
  AND u.pseudo IN ('userTest', 'userInexistantTest');

DELETE FROM public."Members" AS m
USING public."Users" AS u, public."Groups" AS g
WHERE m."user" = u.id
  AND m."group" = g.id
  AND u.pseudo = 'adminGlobalExterneTest'
  AND g.name = 'groupTest';

DELETE FROM public."Users"
WHERE pseudo = 'userInexistantTest';

INSERT INTO public."Users"
SELECT *
FROM public."Parcours1_Missing_User_Backup";

INSERT INTO public."Members"
SELECT *
FROM public."Parcours1_Members_Backup";

DROP TABLE public."Parcours1_Members_Backup";
DROP TABLE public."Parcours1_Missing_User_Backup";

COMMIT;

SELECT 'Restauration Parcours 1 terminée.' AS status;
