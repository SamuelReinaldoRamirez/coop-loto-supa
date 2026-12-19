
BEGIN;

-- ============================================================================
-- 1. VÉRIFICATION DES COMPTES ET DU GROUPE NÉCESSAIRES
-- ============================================================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'userTest'
    ) THEN
        RAISE EXCEPTION 'Le compte userTest est introuvable.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'adminGlobalExterneTest'
    ) THEN
        RAISE EXCEPTION 'Le compte adminGlobalExterneTest est introuvable.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Groups"
        WHERE name = 'groupTest'
    ) THEN
        RAISE EXCEPTION 'Le groupe groupTest est introuvable.';
    END IF;
END $$;

DO $$
BEGIN
    IF to_regclass('public."Parcours1_Members_Backup"') IS NOT NULL
       OR to_regclass('public."Parcours1_Missing_User_Backup"') IS NOT NULL THEN
        RAISE EXCEPTION
            'Une sauvegarde Parcours 1 existe déjà; exécuter '
            'reset_test_suite.sql avant de recommencer.';
    END IF;
END $$;

CREATE TABLE public."Parcours1_Members_Backup" AS
SELECT m.*
FROM public."Members" AS m
JOIN public."Users" AS u ON u.id = m."user"
WHERE u.pseudo IN ('userTest', 'userInexistantTest')
   OR (
       u.pseudo = 'adminGlobalExterneTest'
       AND m."group" = (
           SELECT id
           FROM public."Groups"
           WHERE name = 'groupTest'
       )
   );

CREATE TABLE public."Parcours1_Missing_User_Backup" AS
SELECT *
FROM public."Users"
WHERE pseudo = 'userInexistantTest';


-- ============================================================================
-- 2. NETTOYAGE DES ANCIENNES LIGNES MEMBERS
-- ============================================================================

-- userTest doit n'avoir aucune ligne Members, quel que soit le groupe.
-- Cela supprime notamment :
--   - les adhésions acceptées ;
--   - les demandes en attente ;
--   - les demandes refusées ;
--   - les éventuelles demandes d'administration (adminStatus).

DELETE FROM public."Members" AS m
USING public."Users" AS u
WHERE m."user" = u.id
  AND u.pseudo = 'userTest';


-- adminGlobalExterneTest doit être extérieur à groupTest.
-- On supprime uniquement son éventuelle ligne pour ce groupe.

DELETE FROM public."Members" AS m
USING public."Users" AS u,
      public."Groups" AS g
WHERE m."user" = u.id
  AND m."group" = g.id
  AND u.pseudo = 'adminGlobalExterneTest'
  AND g.name = 'groupTest';


-- ============================================================================
-- 3. SUPPRESSION DE userInexistantTest S'IL EXISTE
-- ============================================================================

-- Les lignes Members éventuelles sont supprimées avant le compte.
-- Les autres dépendances seront supprimées automatiquement uniquement si
-- leurs clés étrangères sont configurées avec ON DELETE CASCADE.

DELETE FROM public."Members" AS m
USING public."Users" AS u
WHERE m."user" = u.id
  AND u.pseudo = 'userInexistantTest';

DELETE FROM public."Users"
WHERE pseudo = 'userInexistantTest';


-- ============================================================================
-- 4. VÉRIFICATION DES CONDITIONS INITIALES
-- ============================================================================

DO $$
DECLARE
    user_test_id INTEGER;
    admin_test_id INTEGER;
    group_test_id INTEGER;
BEGIN

    SELECT id INTO user_test_id
    FROM public."Users"
    WHERE pseudo = 'userTest';

    SELECT id INTO admin_test_id
    FROM public."Users"
    WHERE pseudo = 'adminGlobalExterneTest';

    SELECT id INTO group_test_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    -- userTest ne doit avoir aucune ligne Members.
    IF EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = user_test_id
    ) THEN
        RAISE EXCEPTION
            'Échec : userTest possède encore une ligne Members.';
    END IF;

    -- adminGlobalExterneTest ne doit pas être membre de groupTest.
    IF EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = admin_test_id
          AND "group" = group_test_id
    ) THEN
        RAISE EXCEPTION
            'Échec : adminGlobalExterneTest possède encore une ligne Members pour groupTest.';
    END IF;

    -- userInexistantTest ne doit pas exister.
    IF EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'userInexistantTest'
    ) THEN
        RAISE EXCEPTION
            'Échec : userInexistantTest existe encore.';
    END IF;

    RAISE NOTICE 'Conditions initiales vérifiées avec succès.';
    RAISE NOTICE 'userTest ID : %', user_test_id;
    RAISE NOTICE 'adminGlobalExterneTest ID : %', admin_test_id;
    RAISE NOTICE 'groupTest ID : %', group_test_id;

END $$;

COMMIT;
