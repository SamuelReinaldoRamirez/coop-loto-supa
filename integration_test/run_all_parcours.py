import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path


ROOT_DIR = Path(__file__).resolve().parent.parent
SQL_DIR = ROOT_DIR / "sql_scripts"
TEST_DIR = ROOT_DIR / "integration_test"


PASSWORD_DEFAULTS = {
    "TEST_USER_PASSWORD": "aaaaaa",
    "TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD": "aaaaaa",
    "TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD": "aaaaaa",
    "TEST_ADMIN_GROUPE_PASSWORD": "aaaaaa",
    "TEST_ADMIN_GLOBAL_PASSWORD": "aaaaaa",
    "TEST_MEMBER_PASSWORD": "aaaaaa",
}


def load_dotenv_file(dotenv_path: Path) -> None:
    if not dotenv_path.is_file():
        return

    for raw_line in dotenv_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[7:].lstrip()
        if "=" not in line:
            continue

        name, value = line.split("=", 1)
        name = name.strip()
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
            value = value[1:-1]

        if name and name not in os.environ:
            os.environ[name] = value


def load_environment() -> None:
    load_dotenv_file(ROOT_DIR / ".env")
    load_dotenv_file(ROOT_DIR / "backend" / ".env")


def execute_sql_script(sql_path: Path, database_url: str) -> None:
    try:
        import psycopg2
    except ImportError as error:
        raise RuntimeError(
            "Le paquet Python 'psycopg2' est requis. "
            "Installez-le avec : py -m pip install psycopg2-binary"
        ) from error

    print(f"[SQL] Execution de {sql_path.name}")
    connection = psycopg2.connect(database_url)
    try:
        with connection.cursor() as cursor:
            cursor.execute(sql_path.read_text(encoding="utf-8"))
        connection.commit()
        print(f"[SQL] {sql_path.name} execute avec succes.")
    except Exception:
        connection.rollback()
        raise
    finally:
        connection.close()


def dart_defines(parcours: int, phase: str) -> list[str]:
    names = {
        1: ["TEST_USER_PASSWORD", "TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD"],
        2: [
            "TEST_USER_PASSWORD",
            "TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD",
            "TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD",
            "TEST_ADMIN_GROUPE_PASSWORD",
        ],
        3: [
            "TEST_USER_PASSWORD",
            "TEST_MEMBER_PASSWORD",
            "TEST_ADMIN_GROUPE_PASSWORD",
        ],
        4: [
            "TEST_ADMIN_GLOBAL_PASSWORD",
            "TEST_ADMIN_GROUPE_PASSWORD",
            "TEST_MEMBER_PASSWORD",
            "TEST_USER_PASSWORD",
        ],
        5: ["TEST_MEMBER_PASSWORD"],
        6: ["TEST_ADMIN_GLOBAL_PASSWORD", "TEST_MEMBER_PASSWORD"],
    }

    defines = [
        f"--dart-define={name}={os.getenv(name, PASSWORD_DEFAULTS[name])}"
        for name in names[parcours]
    ]
    if parcours == 3:
        defines.append(f"--dart-define=TEST_PARCOURS3_PHASE={phase}")
    return defines


def execute_flutter_test(test_path: Path, emulator_id: str, parcours: int, phase: str) -> None:
    arguments = [
        "test",
        str(test_path.relative_to(ROOT_DIR)),
        "-d",
        emulator_id,
        *dart_defines(parcours, phase),
    ]
    print(f"[FLUTTER] Lancement de {test_path.name} sur {emulator_id}.")
    environment = os.environ.copy()
    if os.name == "nt":
        flutter_bat = shutil.which("flutter")
        if flutter_bat is None:
            raise FileNotFoundError("flutter.bat est introuvable dans PATH.")

        sdk_root = Path(flutter_bat).resolve().parent.parent
        dart = sdk_root / "bin" / "cache" / "dart-sdk" / "bin" / "dart.exe"
        package_config = (
            sdk_root / "packages" / "flutter_tools" / ".dart_tool"
            / "package_config.json"
        )
        snapshot = sdk_root / "bin" / "cache" / "flutter_tools.snapshot"
        for required_file in (dart, package_config, snapshot):
            if not required_file.is_file():
                raise FileNotFoundError(
                    f"Fichier Flutter requis introuvable : {required_file}"
                )

        environment["FLUTTER_ROOT"] = str(sdk_root)
        command = [
            str(dart),
            f"--packages={package_config}",
            str(snapshot),
            *arguments,
        ]
    else:
        command = ["flutter", *arguments]

    subprocess.run(command, cwd=ROOT_DIR, check=True, env=environment)
    print(f"[FLUTTER] Parcours {parcours} termine avec succes.")


def reset_test_suite(reset_path: Path, database_url: str) -> None:
    if not reset_path.is_file():
        raise FileNotFoundError(f"Script de restauration introuvable : {reset_path}")
    execute_sql_script(reset_path, database_url)


def validate_fixture_users(database_url: str) -> None:
    try:
        import psycopg2
    except ImportError as error:
        raise RuntimeError(
            "Le paquet Python 'psycopg2' est requis. "
            "Installez-le avec : py -m pip install psycopg2-binary"
        ) from error

    required = [
        "userTest",
        "adminGlobalExterneTest",
        "adminGlobalMembreTest",
        "adminGroupeTest",
        "adminGlobalTest",
        "membreTest",
    ]
    connection = psycopg2.connect(database_url)
    try:
        with connection.cursor() as cursor:
            cursor.execute(
                'SELECT pseudo FROM public."Users" WHERE pseudo = ANY(%s)',
                (required,),
            )
            present = {row[0] for row in cursor.fetchall()}
    finally:
        connection.close()

    missing = [pseudo for pseudo in required if pseudo not in present]
    if missing:
        raise RuntimeError(
            "Comptes de test absents de public.\"Users\" : "
            + ", ".join(missing)
        )


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Prepare Supabase puis lance les parcours Flutter 1 a 6."
    )
    parser.add_argument("-d", "--device", default=os.getenv("EMULATOR_ID", "emulator-5554"))
    parser.add_argument(
        "--phase3",
        choices=("refus", "expiration"),
        default=os.getenv("TEST_PARCOURS3_PHASE", "refus"),
    )
    args = parser.parse_args()

    load_environment()
    database_url = os.getenv("SUPABASE_DB_URL") or os.getenv("DATABASE_URL")
    if not database_url:
        print(
            "[ERREUR] SUPABASE_DB_URL ou DATABASE_URL n'est pas definie.",
            file=sys.stderr,
        )
        return 2

    reset_path = SQL_DIR / "reset_test_suite.sql"
    try:
        print("[RESET] Restauration de l'etat de reference avant la suite.")
        reset_test_suite(reset_path, database_url)
        validate_fixture_users(database_url)

        for parcours in range(1, 7):
            print("\n" + "=" * 70)
            print(f"PARCOURS {parcours} / 6")
            print("=" * 70)

            if parcours == 3 and args.phase3 == "expiration":
                sql_path = SQL_DIR / "prepare_parcours_3_expiration_test.sql"
            else:
                sql_path = SQL_DIR / f"prepare_parcours_{parcours}_test.sql"
            test_path = TEST_DIR / f"parcours_{parcours}.dart"

            if not test_path.exists():
                raise FileNotFoundError(f"Test introuvable : {test_path}")

            if sql_path.exists():
                execute_sql_script(sql_path, database_url)
            else:
                print(f"[SQL] Aucun script {sql_path.name} trouve.")

            execute_flutter_test(test_path, args.device, parcours, args.phase3)

            if parcours in (3, 4):
                post_path = SQL_DIR / f"post_parcours_{parcours}_test.sql"
                if post_path.is_file():
                    execute_sql_script(post_path, database_url)

    except Exception as run_error:
        print(
            "\n[RESET] Une etape a echoue; restauration de l'etat de reference.",
            file=sys.stderr,
        )
        try:
            reset_test_suite(reset_path, database_url)
        except Exception as reset_error:
            raise RuntimeError(
                f"Echec de la suite ({run_error}) et echec de la restauration "
                f"({reset_error})."
            ) from run_error
        raise

    print("\n[RESET] Restauration de l'etat de reference apres la suite.")
    reset_test_suite(reset_path, database_url)
    print("\nTous les parcours 1 a 6 ont ete executes avec succes.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except subprocess.CalledProcessError as error:
        print(
            f"\n[ERREUR] Un test Flutter a echoue (code {error.returncode}).",
            file=sys.stderr,
        )
        raise SystemExit(error.returncode)
    except Exception as error:
        print(f"\n[ERREUR] {error}", file=sys.stderr)
        raise SystemExit(1)
