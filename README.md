# coop_loto_supa

starting project : 

backend : 
cd backend
source venv/Scripts/activate
python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload

frontend : 
flutter emulators --launch Pixel_9_API_35
flutter emulators --launch Pixel_7_API_VanillaIceCream
flutter run

ou

-----------------------
arreter les processus bloqués :

powershell.exe -NoProfile -Command 'Get-Process -Name emulator,qemu-system-x86_64 -ErrorAction SilentlyContinue | Stop-Process -Force'

adb kill-server
adb start-server
adb devices -l

LANCER EMULATEUR : 
"$LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" -avd Pixel_9_API_35 -no-snapshot-load -gpu host -no-boot-anim -verbose 2>&1 | tee /tmp/pixel9-emulator-verbose.log

OU

"$LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" -avd Pixel_9_API_35 -gpu swiftshader -feature -Vulkan -no-snapshot-load -verbose

Les options qui ont permis le démarrage sont :
- -no-snapshot-load : évite de charger un snapshot de démarrage potentiellement défectueux.
- -gpu host : utilise l’accélération graphique de la machine.
- -no-boot-anim : désactive l’animation de démarrage pour accélérer le lancement.

kill : adb -s emulator-5554 emu kill
adb emu kill

lancement standard par flutter : 
command flutter -v emulators --launch Pixel_9_API_35
-----------------------

-------
bash rc
notepad.exe "$(cygpath -w ~/.bashrc)"
-------

------------
echo "===== ARRET DES ANCIENS PROCESSUS ====="
powershell.exe -NoProfile -Command "Get-Process -Name emulator,qemu-system-x86_64 -ErrorAction SilentlyContinue | Stop-Process -Force"

sleep 3

echo
echo "===== NETTOYAGE ADB ====="
adb kill-server
sleep 2
adb start-server

echo
echo "===== LANCEMENT DIRECT AVEC JOURNAL NEUF ====="
nohup "$LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" \
  -avd Pixel_9_API_35 \
  -no-snapshot-load \
  -gpu host \
  -no-boot-anim \
  -verbose \
  >/tmp/pixel9-diagnostic-20261017.log 2>&1 &
---

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Tests d'intégration (Git Bash)

Avec l'émulateur Android déjà démarré, depuis la racine du projet :

```bash
py integration_test/run_all_parcours.py -d emulator-5554
```

Le lanceur restaure l'état de référence une fois au démarrage, puis exécute
pour chaque parcours la même séquence : `prepare_parcours_i_test.sql`,
`parcours_i.dart`, puis `post_parcours_i_test.sql`. Le script post-test restaure
l'état sauvegardé avant le test, y compris si Flutter échoue. Les lanceurs
individuels utilisent la même séquence après avoir restauré l'état de référence.
Ainsi, un parcours démarre de la même base qu'il soit lancé seul ou dans la suite.
Le parcours 3 utilise `prepare_parcours_3_test.sql` pour préparer deux
utilisateurs : le test fait refuser la demande de `userTest` et vérifie
immédiatement que le délai de 24 heures bloque une nouvelle demande; il se
connecte ensuite au compte temporaire préparé avec un refus datant de plus de
24 heures et vérifie qu'il peut redemander à rejoindre le groupe. Le compte
temporaire est supprimé par le script post-test ou le reset.

Pour lancer un seul parcours :

```bash
py integration_test/run_parcours_1.py -d emulator-5554
py integration_test/run_parcours_2.py -d emulator-5554
py integration_test/run_parcours_3.py -d emulator-5554
py integration_test/run_parcours_4.py -d emulator-5554
py integration_test/run_parcours_5.py -d emulator-5554
py integration_test/run_parcours_6.py -d emulator-5554
```

Chaque lanceur individuel restaure d'abord l'état de référence, puis exécute
`prepare_parcours_i_test.sql`, lance `parcours_i.dart` et termine par
`post_parcours_i_test.sql`. Les six scripts post-test sont obligatoires et
restaurent l'état sauvegardé avant le test.
