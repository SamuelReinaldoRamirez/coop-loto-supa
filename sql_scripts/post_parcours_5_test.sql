-- Restore groupTest grids and membreTest credits after Parcours 5.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours5_Group_grids_Backup"') IS NULL
       OR to_regclass('public."Parcours5_Credits_Backup"') IS NULL THEN
        RAISE EXCEPTION
            'Sauvegarde Parcours 5 absente; exécuter prepare_parcours_5_test.sql.';
    END IF;
END $$;

DO $$
DECLARE
    group_id BIGINT;
    grid_sequence REGCLASS;
    max_grid_id BIGINT;
    sequence_last_value BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    IF group_id IS NULL THEN
        RAISE EXCEPTION 'groupTest est introuvable pendant la restauration.';
    END IF;

    DELETE FROM public."Group_grids"
    WHERE "group" = group_id;

    INSERT INTO public."Group_grids"
    SELECT *
    FROM public."Parcours5_Group_grids_Backup";

    UPDATE public."Users" AS u
    SET credits = backup.credits
    FROM public."Parcours5_Credits_Backup" AS backup
    WHERE u.id = backup.id;

    IF EXISTS (
        (
            SELECT *
            FROM public."Group_grids"
            WHERE "group" = group_id
            EXCEPT
            SELECT *
            FROM public."Parcours5_Group_grids_Backup"
        )
        UNION ALL
        (
            SELECT *
            FROM public."Parcours5_Group_grids_Backup"
            EXCEPT
            SELECT *
            FROM public."Group_grids"
            WHERE "group" = group_id
        )
    ) THEN
        RAISE EXCEPTION 'La restauration des grilles du Parcours 5 est incomplète.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public."Parcours5_Credits_Backup" AS backup
        JOIN public."Users" AS u ON u.id = backup.id
        WHERE u.credits IS DISTINCT FROM backup.credits
    ) THEN
        RAISE EXCEPTION 'La restauration des crédits du Parcours 5 est incomplète.';
    END IF;

    SELECT pg_get_serial_sequence('public."Group_grids"', 'id')::regclass
    INTO grid_sequence;

    IF grid_sequence IS NOT NULL THEN
        SELECT MAX(id)
        INTO max_grid_id
        FROM public."Group_grids";

        SELECT pg_sequence_last_value(grid_sequence)
        INTO sequence_last_value;

        PERFORM setval(
            grid_sequence,
            GREATEST(
                COALESCE(max_grid_id, 1),
                COALESCE(sequence_last_value, 1)
            ),
            TRUE
        );
    END IF;
END $$;

DROP TABLE public."Parcours5_Group_grids_Backup";
DROP TABLE public."Parcours5_Credits_Backup";

COMMIT;

SELECT 'Restauration Parcours 5 terminée.' AS status;
