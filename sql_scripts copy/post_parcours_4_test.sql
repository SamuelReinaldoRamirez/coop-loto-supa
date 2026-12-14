-- Restauration Parcours 4.
-- À exécuter même si le test a échoué après une mutation.

BEGIN;

DO $$
BEGIN
    IF to_regclass('public."Parcours4_Members_Backup"') IS NULL THEN
        RAISE EXCEPTION
            'Sauvegarde Parcours4_Members_Backup introuvable.';
    END IF;
END $$;

DELETE FROM public."Members" m
USING public."Users" u, public."Groups" g
WHERE m."user" = u.id
  AND m."group" = g.id
  AND u.pseudo IN (
      'adminGlobalTest',
      'adminGroupeTest',
      'membreTest',
      'userTest'
  )
  AND g.name = 'groupTest';

INSERT INTO public."Members"
SELECT *
FROM public."Parcours4_Members_Backup";

DO $$
DECLARE
    group_id BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    IF EXISTS (
        (
            SELECT m.*
            FROM public."Members" m
            JOIN public."Users" u ON u.id = m."user"
            WHERE u.pseudo IN (
                'adminGlobalTest',
                'adminGroupeTest',
                'membreTest',
                'userTest'
            )
              AND m."group" = group_id
            EXCEPT
            SELECT * FROM public."Parcours4_Members_Backup"
        )
        UNION ALL
        (
            SELECT * FROM public."Parcours4_Members_Backup"
            EXCEPT
            SELECT m.*
            FROM public."Members" m
            JOIN public."Users" u ON u.id = m."user"
            WHERE u.pseudo IN (
                'adminGlobalTest',
                'adminGroupeTest',
                'membreTest',
                'userTest'
            )
              AND m."group" = group_id
        )
    ) THEN
        RAISE EXCEPTION 'La restauration Parcours 4 est incomplète.';
    END IF;
END $$;

DROP TABLE public."Parcours4_Members_Backup";
COMMIT;

SELECT 'Restauration Parcours 4 terminée.' AS status;
