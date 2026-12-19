-- Le parcours 6 reste en lecture seule : vérifier que les tirages sont inchangés.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours6_Draws_Backup"') IS NULL THEN
        RAISE EXCEPTION
            'Sauvegarde Parcours 6 absente; exécuter prepare_parcours_6_test.sql.';
    END IF;

    IF EXISTS (
        (
            SELECT *
            FROM public."Draws"
            EXCEPT
            SELECT *
            FROM public."Parcours6_Draws_Backup"
        )
        UNION ALL
        (
            SELECT *
            FROM public."Parcours6_Draws_Backup"
            EXCEPT
            SELECT *
            FROM public."Draws"
        )
    ) THEN
        RAISE EXCEPTION
            'Le parcours 6 a modifié Draws alors qu’il doit rester en lecture seule.';
    END IF;
END $$;

DROP TABLE public."Parcours6_Draws_Backup";

COMMIT;

SELECT 'Vérification Parcours 6 terminée; les tirages sont inchangés.' AS status;
