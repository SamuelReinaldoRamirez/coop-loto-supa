-- Préconditions Parcours 5.
-- Ce script est volontairement non destructif : le schéma des grilles et
-- l'historique des crédits ne sont pas présents dans le dépôt.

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
        FROM public."Members"
        WHERE "user" = member_id
          AND "group" = group_id
          AND request_status = 'accepted'
          AND "adminStatus" IS DISTINCT FROM 'accepted'
    ) THEN
        RAISE EXCEPTION
            'membreTest doit être membre simple accepté de groupTest.';
    END IF;
END $$;

SELECT u.pseudo, u.credits AS starting_credits
FROM public."Users" u
WHERE u.pseudo = 'membreTest';

-- Avant le test, sauvegarder les lignes des grilles de groupTest et le solde
-- initial, en incluant les tables liées de transactions. Les identifiants
-- créés sont imprimés en rouge par le test. Ne supprimer aucune grille à
-- partir d'un nom de table supposé.
SELECT table_schema, table_name, column_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND column_name IN (
      'draw_date',
      'numbers',
      'stars',
      'n1',
      'n2',
      'n3',
      'n4',
      'n5',
      'e1',
      'e2',
      'author_pseudo',
      'user',
      'user_id',
      'group',
      'group_id'
  )
ORDER BY table_name, ordinal_position;
