
import os
import sys
import subprocess
from pathlib import Path

import psycopg2


# =====================================================================
# CONFIGURATION
# =====================================================================

ROOT_DIR = Path(__file__).resolve().parent

SQL_DIR = ROOT_DIR / "sql_scripts"
TEST_DIR = ROOT_DIR / "integration_test"

NB_PARCOURS = 6

# Identifiant de ton émulateur Android
EMULATOR_ID = os.getenv("EMULATOR_ID", "emulator-5554")

# URL de connexion PostgreSQL Supabase
SUPABASE_DB_URL = os.getenv("SUPABASE_DB_URL")



# =====================================================================
# EXECUTION D'UN SCRIPT SQL SUR SUPABASE
# =====================================================================

def execute_sql_script(sql_path):

    print(f"\n[SUPABASE] Connexion à la base de données...")
    print(f"[SUPABASE] Script : {sql_path.name}")

    if not SUPABASE_DB_URL:
        raise RuntimeError(
            "La variable d'environnement SUPABASE_DB_URL "
            "n'est pas définie."
        )

    sql_content = sql_path.read_text(encoding="utf-8")

    connection = None

    try:
        connection = psycopg2.connect(SUPABASE_DB_URL)

        with connection.cursor() as cursor:
            cursor.execute(sql_content)

        connection.commit()

        print(
            f"[SUPABASE] OK : script {sql_path.name} "
            f"exécuté avec succès."
        )

    except Exception as error:

        if connection:
            connection.rollback()

        print(f"[SUPABASE] ERREUR : {error}")
        raise

    finally:

        if connection:
            connection.close()


# =====================================================================
# EXECUTION D'UN TEST FLUTTER SUR L'EMULATEUR
# =====================================================================

def execute_flutter_test(test_path):

    print(f"\n[FLUTTER] Lancement du test : {test_path.name}")
    print(f"[FLUTTER] Emulateur : {EMULATOR_ID}")

    command = [
        "flutter",
        "test",
        str(test_path.relative_to(ROOT_DIR)),
        "-d",
        EMULATOR_ID
    ]

    subprocess.run(
        command,
        cwd=ROOT_DIR,
        check=True
    )

    print(f"\n[FLUTTER] OK : {test_path.name} terminé.")


# =====================================================================
# EXECUTION DES 7 PARCOURS
# =====================================================================

def main():

    print("\n" + "=" * 70)
    print("          EXECUTION AUTOMATIQUE DES 7 PARCOURS")
    print("=" * 70)

    print(f"\nProjet : {ROOT_DIR}")
    print(f"Emulateur : {EMULATOR_ID}")

    for i in range(1, NB_PARCOURS + 1):

        print("\n")
        print("#" * 70)
        print(f"             PARCOURS {i} / {NB_PARCOURS}")
        print("#" * 70)

        sql_path = SQL_DIR / f"prepare_parcours_{i}_test.sql"
        test_path = TEST_DIR / f"parcours_{i}.dart"

        # -------------------------------------------------------------
        # VERIFICATION DU TEST
        # -------------------------------------------------------------

        if not test_path.exists():

            print(
                f"[ERREUR] Test introuvable : {test_path.name}"
            )

            raise FileNotFoundError(test_path)

        # -------------------------------------------------------------
        # PREPARATION DE LA BASE SUPABASE
        # -------------------------------------------------------------

        if sql_path.exists():

            print(
                f"\n[ETAPE 1] Préparation de la base Supabase."
            )

            execute_sql_script(sql_path)

        else:

            print(
                f"\n[ETAPE 1] Aucun script SQL trouvé pour "
                f"le parcours {i}."
            )

            print(
                "[ETAPE 1] Passage direct au test Flutter."
            )

        # -------------------------------------------------------------
        # EXECUTION DU TEST FLUTTER
        # -------------------------------------------------------------

        print(
            f"\n[ETAPE 2] Exécution du parcours {i}."
        )

        execute_flutter_test(test_path)

        print(
            f"\n[SUCCES] PARCOURS {i} / {NB_PARCOURS} TERMINÉ."
        )

    # =================================================================
    # FIN
    # =================================================================

    print("\n" + "=" * 70)
    print("       TOUS LES PARCOURS ONT ÉTÉ EXÉCUTÉS AVEC SUCCÈS")
    print("=" * 70)


if __name__ == "__main__":

    try:
        main()

    except subprocess.CalledProcessError as error:

        print(
            f"\n[ECHEC] Un test Flutter a échoué "
            f"(code retour : {error.returncode})."
        )

        sys.exit(error.returncode)

    except Exception as error:

        print(f"\n[ECHEC] {error}")

        sys.exit(1)
