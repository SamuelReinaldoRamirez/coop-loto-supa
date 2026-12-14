-- Préconditions non destructives Parcours 6.
-- Les tirages ne sont ni supprimés ni modifiés par le test actuel.

DO $$
DECLARE
    group_id BIGINT;
    member_id BIGINT;
BEGIN
    SELECT id INTO group_id
    FROM public."Groups"
    WHERE name = 'groupTest';

    SELECT id INTO member_id
    FROM public."Users"
    WHERE pseudo = 'membreTest';

    IF group_id IS NULL OR member_id IS NULL THEN
        RAISE EXCEPTION 'groupTest ou membreTest est introuvable.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Users"
        WHERE pseudo = 'adminGlobalTest'
          AND "isSuperAdmin" IS TRUE
    ) THEN
        RAISE EXCEPTION 'adminGlobalTest doit être super-administrateur.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public."Members"
        WHERE "user" = member_id
          AND "group" = group_id
          AND request_status = 'accepted'
    ) THEN
        RAISE EXCEPTION
            'membreTest doit être membre accepté de groupTest.';
    END IF;
END $$;

-- Important : les parcours qui créent des trous d'historique et collectent
-- à nouveau ne sont pas activés avant réception du DDL des tables de tirages
-- et de leurs dépendances. Sauvegarder l'instantané complet avant toute
-- suppression. Le test émet une alerte rouge et ne supprime pas de tirage.
SELECT 'Parcours 6 : préconditions vérifiées; aucune donnée de tirage modifiée.'
    AS status;
