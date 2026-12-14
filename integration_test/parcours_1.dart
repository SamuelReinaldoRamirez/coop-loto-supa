
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'package:coop_loto_supa/main.dart' show MyApp;
import 'package:coop_loto_supa/services/api_service.dart';
import 'package:coop_loto_supa/services/auth_service.dart';

// /// ============================================================================
// /// PARCOURS 1 : AUTHENTIFICATION, SESSION, NAVIGATION ET VISIBILITÉ DES GROUPES
// /// ============================================================================
// ///
// /// BLOC 1 - CONDITIONS INITIALES
// /// 
// /// 
// // BEGIN;

// // -- ============================================================================
// // -- 1. VÉRIFICATION DES COMPTES ET DU GROUPE NÉCESSAIRES
// // -- ============================================================================

// // DO $$
// // BEGIN
// //     IF NOT EXISTS (
// //         SELECT 1
// //         FROM public."Users"
// //         WHERE pseudo = 'userTest'
// //     ) THEN
// //         RAISE EXCEPTION 'Le compte userTest est introuvable.';
// //     END IF;

// //     IF NOT EXISTS (
// //         SELECT 1
// //         FROM public."Users"
// //         WHERE pseudo = 'adminGlobalExterneTest'
// //     ) THEN
// //         RAISE EXCEPTION 'Le compte adminGlobalExterneTest est introuvable.';
// //     END IF;

// //     IF NOT EXISTS (
// //         SELECT 1
// //         FROM public."Groups"
// //         WHERE name = 'groupTest'
// //     ) THEN
// //         RAISE EXCEPTION 'Le groupe groupTest est introuvable.';
// //     END IF;
// // END $$;


// // -- ============================================================================
// // -- 2. NETTOYAGE DES ANCIENNES LIGNES MEMBERS
// // -- ============================================================================

// // -- userTest doit n'avoir aucune ligne Members, quel que soit le groupe.
// // -- Cela supprime notamment :
// // --   - les adhésions acceptées ;
// // --   - les demandes en attente ;
// // --   - les demandes refusées ;
// // --   - les éventuelles demandes d'administration (adminStatus).

// // DELETE FROM public."Members" AS m
// // USING public."Users" AS u
// // WHERE m."user" = u.id
// //   AND u.pseudo = 'userTest';


// // -- adminGlobalExterneTest doit être extérieur à groupTest.
// // -- On supprime uniquement son éventuelle ligne pour ce groupe.

// // DELETE FROM public."Members" AS m
// // USING public."Users" AS u,
// //       public."Groups" AS g
// // WHERE m."user" = u.id
// //   AND m."group" = g.id
// //   AND u.pseudo = 'adminGlobalExterneTest'
// //   AND g.name = 'groupTest';


// // -- ============================================================================
// // -- 3. SUPPRESSION DE userInexistantTest S'IL EXISTE
// // -- ============================================================================

// // -- Les lignes Members éventuelles sont supprimées avant le compte.
// // -- Les autres dépendances seront supprimées automatiquement uniquement si
// // -- leurs clés étrangères sont configurées avec ON DELETE CASCADE.

// // DELETE FROM public."Members" AS m
// // USING public."Users" AS u
// // WHERE m."user" = u.id
// //   AND u.pseudo = 'userInexistantTest';

// // DELETE FROM public."Users"
// // WHERE pseudo = 'userInexistantTest';


// // -- ============================================================================
// // -- 4. VÉRIFICATION DES CONDITIONS INITIALES
// // -- ============================================================================

// // DO $$
// // DECLARE
// //     user_test_id INTEGER;
// //     admin_test_id INTEGER;
// //     group_test_id INTEGER;
// // BEGIN

// //     SELECT id INTO user_test_id
// //     FROM public."Users"
// //     WHERE pseudo = 'userTest';

// //     SELECT id INTO admin_test_id
// //     FROM public."Users"
// //     WHERE pseudo = 'adminGlobalExterneTest';

// //     SELECT id INTO group_test_id
// //     FROM public."Groups"
// //     WHERE name = 'groupTest';

// //     -- userTest ne doit avoir aucune ligne Members.
// //     IF EXISTS (
// //         SELECT 1
// //         FROM public."Members"
// //         WHERE "user" = user_test_id
// //     ) THEN
// //         RAISE EXCEPTION
// //             'Échec : userTest possède encore une ligne Members.';
// //     END IF;

// //     -- adminGlobalExterneTest ne doit pas être membre de groupTest.
// //     IF EXISTS (
// //         SELECT 1
// //         FROM public."Members"
// //         WHERE "user" = admin_test_id
// //           AND "group" = group_test_id
// //     ) THEN
// //         RAISE EXCEPTION
// //             'Échec : adminGlobalExterneTest possède encore une ligne Members pour groupTest.';
// //     END IF;

// //     -- userInexistantTest ne doit pas exister.
// //     IF EXISTS (
// //         SELECT 1
// //         FROM public."Users"
// //         WHERE pseudo = 'userInexistantTest'
// //     ) THEN
// //         RAISE EXCEPTION
// //             'Échec : userInexistantTest existe encore.';
// //     END IF;

// //     RAISE NOTICE 'Conditions initiales vérifiées avec succès.';
// //     RAISE NOTICE 'userTest ID : %', user_test_id;
// //     RAISE NOTICE 'adminGlobalExterneTest ID : %', admin_test_id;
// //     RAISE NOTICE 'groupTest ID : %', group_test_id;

// // END $$;

// // COMMIT;

// ///
// /// 1. UTILISATEURS
// ///
// ///    userInexistantTest
// ///      - Ne doit pas exister dans Users.
// ///
// ///    userTest
// ///      - Compte normal, non super-administrateur.
// ///      - Mot de passe fourni par TEST_USER_PASSWORD.
// ///      - Aucun groupe accepté.
// ///      - Aucune ligne Members pour groupTest.
// ///      - Aucune demande en attente ou aucun délai de refus actif.
// ///
// ///    adminGlobalExterneTest
// ///      - Super-administrateur global.
// ///      - Mot de passe fourni par TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD.
// ///      - Aucune ligne Members pour groupTest.
// ///
// /// 2. GROUPE
// ///
// ///    groupTest
// ///      - Doit exister dans Groups.
// ///      - Doit être visible par un utilisateur non-membre.
// ///      - Son nom exact est groupTest.
// ///      - Son identifiant doit être numérique.
// ///
// /// 3. CONFIGURATION
// ///
// ///    - Le stockage sécurisé doit être vide au démarrage.
// ///    - Le backend doit être accessible.
// ///    - Aucun token ne doit être conservé en mémoire par ApiService.
// ///
// /// 4. MOTS DE PASSE
// ///
// ///    Transmis au lancement avec :
// ///
// ///      --dart-define=TEST_USER_PASSWORD=...
// ///      --dart-define=TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD=...
// ///
// /// ============================================================================
// /// BLOC 2 - DESCRIPTION DU TEST
// /// ============================================================================
// ///
// /// ÉTAPE 1 - Connexion avec un utilisateur inexistant.
// /// ÉTAPE 2 - Connexion avec un mauvais mot de passe.
// /// ÉTAPE 3 - Connexion normale de userTest.
// /// ÉTAPE 4 - Remontage de MyApp et restauration de session.
// /// ÉTAPE 5 - Navigation vers la page des crédits.
// /// ÉTAPE 6 - Mes groupes et recherche de groupTest.
// /// ÉTAPE 7 - Connexion de adminGlobalExterneTest et consultation du groupe.
// /// ÉTAPE 8 - Déconnexion finale et vérification de la session supprimée.
// ///
// /// Le test ne déclenche aucune mutation métier :
// ///    - aucune demande d'adhésion ;
// ///    - aucun paiement ;
// ///    - aucune création ou suppression de groupe ;
// ///    - aucune création ou suppression de grille ou de tirage.
// ///
// /// Le remontage de MyApp n'est pas un véritable redémarrage à froid
// /// du processus Android.
// ///
// /// ============================================================================
// /// BLOC 3 - SITUATION FINALE
// /// ============================================================================
// ///
// /// SESSION LOCALE
// ///    - Token supprimé.
// ///    - Pseudo supprimé.
// ///    - Indicateur super-administrateur désactivé.
// ///    - Header Authorization supprimé.
// ///    - Application sur Login.
// ///
// /// BASE DE DONNÉES
// ///    - Aucune donnée métier modifiée.
// ///    - Aucune restauration SQL nécessaire.
// ///
// /// ============================================================================

const String _userTestPseudo = 'userTest';
const String _adminGlobalExternePseudo = 'adminGlobalExterneTest';
const String _userInexistantPseudo = 'userInexistantTest';

const String _targetGroupName = 'groupTest';

const String _userTestPassword =
    String.fromEnvironment('TEST_USER_PASSWORD');

const String _adminGlobalExternePassword =
    String.fromEnvironment('TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD');

const Duration _uiPollInterval = Duration(milliseconds: 100);
const int _maxUiPolls = 200;

// ============================================================================
// ATTENTES ET NAVIGATION
// ============================================================================

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  String description = 'élément attendu',
}) async {
  for (var attempt = 0; attempt < _maxUiPolls; attempt++) {
    await tester.pump(_uiPollInterval);

    if (finder.evaluate().isNotEmpty) {
      return;
    }

    await tester.runAsync(
      () => Future<void>.delayed(_uiPollInterval),
    );
  }

  expect(
    finder,
    findsOneWidget,
    reason: 'Délai dépassé en attendant : $description',
  );
}

Future<void> _waitForLoginPage(WidgetTester tester) async {
  await _waitFor(
    tester,
    find.text('Login'),
    description: 'le titre de la page Login',
  );

  await _waitFor(
    tester,
    find.text('Se connecter'),
    description: 'le bouton de connexion',
  );

  expect(find.byType(TextField), findsNWidgets(2));
  expect(find.text('Se connecter'), findsOneWidget);
}

Future<void> _waitForHomePage(WidgetTester tester) async {
  await _waitFor(
    tester,
    find.textContaining('Coop Loto', findRichText: true),
    description: 'le titre Coop Loto de la page d’accueil',
  );
}

Future<void> _waitForLoginErrorToDisappear(
  WidgetTester tester,
) async {
  final errorFinder = find.textContaining('Login failed:');

  for (var attempt = 0; attempt < _maxUiPolls; attempt++) {
    await tester.pump(_uiPollInterval);

    if (errorFinder.evaluate().isEmpty) {
      return;
    }

    await tester.runAsync(
      () => Future<void>.delayed(_uiPollInterval),
    );
  }

  expect(
    errorFinder,
    findsNothing,
    reason: 'Le précédent message Login failed: est toujours affiché.',
  );
}

Future<void> _submitLogin(
  WidgetTester tester, {
  required String pseudo,
  required String password,
}) async {
  await _waitForLoginErrorToDisappear(tester);

  await _waitFor(
    tester,
    find.text('Se connecter'),
    description: 'le bouton de connexion disponible',
  );

  final fields = find.byType(TextField);

  expect(fields, findsNWidgets(2));

  await tester.enterText(fields.at(0), pseudo);
  await tester.enterText(fields.at(1), password);

  debugPrint('[PARCOURS 1] Soumission du formulaire pour "$pseudo".');

  await tester.tap(
    find.text('Se connecter'),
    warnIfMissed: true,
  );

  await tester.pump();
}

Future<void> _tapBackButton(WidgetTester tester) async {
  final appBar = find.byType(AppBar);

  final backIcon = find.descendant(
    of: appBar,
    matching: find.byIcon(Icons.arrow_back),
  );

  expect(
    backIcon,
    findsWidgets,
    reason: 'Aucune icône de retour trouvée dans l’AppBar.',
  );

  await tester.tap(backIcon.first);
  await tester.pump();
}

Future<void> _tapBottomNavigationItem(
  WidgetTester tester,
  String label,
) async {
  debugPrint('[NAVIGATION] Recherche de l’onglet "$label".');

  final item = find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );

  await _waitFor(
    tester,
    item,
    description: 'l’onglet "$label"',
  );

  // Vérifie que l'élément est effectivement visible à l'écran.
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();

  final position = tester.getCenter(item);
  final screenSize = tester.view.physicalSize /
      tester.view.devicePixelRatio;

  debugPrint(
    '[NAVIGATION] Position de "$label" : '
    'x=${position.dx.toStringAsFixed(1)}, '
    'y=${position.dy.toStringAsFixed(1)}',
  );

  debugPrint(
    '[NAVIGATION] Taille écran : '
    '${screenSize.width.toStringAsFixed(1)} x '
    '${screenSize.height.toStringAsFixed(1)}',
  );

  expect(
    position.dx >= 0 &&
        position.dx <= screenSize.width &&
        position.dy >= 0 &&
        position.dy <= screenSize.height,
    isTrue,
    reason: 'L’onglet "$label" est en dehors de l’écran.',
  );

  await tester.tap(item);
  await tester.pumpAndSettle();

  debugPrint('[NAVIGATION] Onglet "$label" ouvert.');
}

Future<void> _tapCreditsButton(WidgetTester tester) async {
  final appBar = find.byType(AppBar);

  final creditIcon = find.descendant(
    of: appBar,
    matching: find.byIcon(Icons.credit_card),
  );

  expect(creditIcon, findsWidgets);

  final creditButton = find.ancestor(
    of: creditIcon.first,
    matching: find.byType(InkWell),
  );

  expect(creditButton, findsWidgets);

  debugPrint('[PARCOURS 1] Clic sur le bouton des crédits.');

  await tester.tap(creditButton.first);
  await tester.pump();
}

// ============================================================================
// ATTENTE DU CHARGEMENT DE LA PAGE PUBLIQUE D'UN GROUPE
// ============================================================================

/// Attend que la page publique du groupe soit réellement ouverte.
///
/// Le titre de l'AppBar permet de confirmer la navigation.
/// La section "Ton statut" est ensuite recherchée séparément, car elle peut
/// être située plus bas dans la liste déroulante.
Future<void> _waitForPublicGroupPage(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Attente de l’ouverture de la page publique...',
  );

  await _waitFor(
    tester,
    find.text(
      'Présentation du groupe',
      skipOffstage: false,
    ),
    description: 'la page publique du groupe',
  );

  debugPrint(
    '[GROUPES] Page publique ouverte.',
  );
}

/// Fait défiler la page publique jusqu'à la section "Ton statut".
Future<void> _scrollToGroupStatus(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Recherche de la section "Ton statut"...',
  );

  final statusFinder = find.text(
    'Ton statut',
    skipOffstage: false,
  );

  final scrollables = find.byType(Scrollable);

  expect(
    scrollables,
    findsWidgets,
    reason: 'La page publique doit contenir une zone défilable.',
  );

  debugPrint(
    '[GROUPES] Nombre de Scrollable : ${scrollables.evaluate().length}',
  );

  await tester.scrollUntilVisible(
    statusFinder,
    300,
    scrollable: scrollables.last,
    maxScrolls: 30,
  );

  await tester.pumpAndSettle();

  await _waitFor(
    tester,
    find.text('Ton statut'),
    description: 'la section Ton statut',
  );

  debugPrint(
    '[GROUPES] Section "Ton statut" visible.',
  );
}

/// Attend que le statut du compte connecté soit vérifié par l'API.
///
/// Pour un utilisateur qui n'est pas membre et qui n'a aucune demande
/// en attente ou aucun délai de refus actif, le texte attendu est :
///
/// "Tu ne fais pas encore partie de ce groupe."
///
/// Le bouton doit ensuite être disponible.
Future<void> _waitForGroupStatusVerification(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Attente de la vérification du statut utilisateur...',
  );

  await _waitFor(
    tester,
    find.text('Tu ne fais pas encore partie de ce groupe.'),
    description: 'statut utilisateur : non-membre',
  );

  debugPrint(
    '[GROUPES] Statut vérifié : utilisateur non-membre.',
  );

  await _waitFor(
    tester,
    find.text('Demander à rejoindre le groupe'),
    description: 'bouton de demande d’adhésion',
  );

  debugPrint(
    '[GROUPES] Bouton de demande d’adhésion disponible.',
  );
}

/// Vérifie l'état public d'un utilisateur non-membre.
///
/// Cette fonction est utilisée pour userTest et pour le super-admin externe.
Future<void> _verifyPublicGroupForNonMember(
  WidgetTester tester, {
  required String accountPseudo,
  required int groupId,
}) async {
  debugPrint(
    '[GROUPES] Vérification de la page publique pour "$accountPseudo".',
  );

  await _waitForPublicGroupPage(tester);

  await _waitFor(
    tester,
    find.text('Groupe #$groupId'),
    description: 'l’identifiant du groupe dans la page publique',
  );

  await _scrollToGroupStatus(tester);

  await _waitForGroupStatusVerification(tester);

  expect(
    find.text('Groupe #$groupId'),
    findsOneWidget,
    reason: 'La page publique doit concerner le bon groupe.',
  );

  expect(
    find.text('Ton statut'),
    findsOneWidget,
  );

  expect(
    find.text('Tu ne fais pas encore partie de ce groupe.'),
    findsOneWidget,
    reason: '$accountPseudo doit être affiché comme non-membre.',
  );

  expect(
    find.text('Demander à rejoindre le groupe'),
    findsOneWidget,
    reason:
        '$accountPseudo doit pouvoir demander à rejoindre le groupe.',
  );

  debugPrint(
    '[GROUPES] OK : "$accountPseudo" est affiché comme non-membre '
    'et le bouton de demande est disponible.',
  );
}

// ============================================================================
// APPELS API
// ============================================================================

Future<Map<String, dynamic>> _fetchMe(
  WidgetTester tester,
) async {
  final result = await tester.runAsync(
    () => ApiService().fetchMe(),
  );

  if (result == null) {
    throw StateError('Impossible de récupérer /me depuis le test.');
  }

  return result;
}

Future<List<dynamic>> _fetchGroups(
  WidgetTester tester,
) async {
  final result = await tester.runAsync(
    () => ApiService().fetchGroups(),
  );

  if (result == null) {
    throw StateError('Impossible de récupérer /groups depuis le test.');
  }

  return result;
}

Future<List<dynamic>> _fetchMembers(
  WidgetTester tester,
) async {
  final result = await tester.runAsync(
    () => ApiService().fetchMembers(),
  );

  if (result == null) {
    throw StateError('Impossible de récupérer /members depuis le test.');
  }

  return result;
}

Future<List<dynamic>> _fetchMyGroups(
  WidgetTester tester,
) async {
  final result = await tester.runAsync(
    () => ApiService().fetchMyGroups(),
  );

  if (result == null) {
    throw StateError('Impossible de récupérer /my_groups depuis le test.');
  }

  return result;
}

// ============================================================================
// VÉRIFICATIONS DES DONNÉES
// ============================================================================

Map<String, dynamic>? _findGroupByName(
  List<dynamic> groups,
  String groupName,
) {
  for (final item in groups) {
    if (item is Map && item['name']?.toString() == groupName) {
      return Map<String, dynamic>.from(item);
    }
  }

  return null;
}

bool _hasMembershipRow({
  required List<dynamic> members,
  required int userId,
  required int groupId,
}) {
  for (final item in members) {
    if (item is! Map) continue;

    final rowUserId = int.tryParse(item['user'].toString());
    final rowGroupId = int.tryParse(item['group'].toString());

    if (rowUserId == userId && rowGroupId == groupId) {
      return true;
    }
  }

  return false;
}

// ============================================================================
// RECHERCHE ET OUVERTURE DES GROUPES
// ============================================================================

/// Ouvre la recherche de groupes et filtre sur le nom demandé.
Future<void> _openGroupSearch(WidgetTester tester) async {
  debugPrint('[GROUPES] Ouverture de la recherche.');

  await _tapBottomNavigationItem(tester, 'Recherche');

  final searchField = find.byType(TextField);

  await _waitFor(
    tester,
    searchField,
    description: 'la barre de recherche des groupes',
  );

  expect(searchField, findsOneWidget);

  debugPrint('[GROUPES] Saisie de "$_targetGroupName".');

  await tester.enterText(searchField, _targetGroupName);
  await tester.pump();

  // Vérification que la recherche a bien filtré les groupes.
  final groupResult = find.text(
    _targetGroupName,
    skipOffstage: false,
  );

  await _waitFor(
    tester,
    groupResult,
    description: 'le résultat $_targetGroupName',
  );

  debugPrint(
    '[GROUPES] Nombre de résultats "$_targetGroupName" : '
    '${groupResult.evaluate().length}',
  );

  // ---------------------------------------------------------------
  // Fermeture du clavier Android
  // ---------------------------------------------------------------

  debugPrint('[GROUPES] Fermeture du clavier.');

  // Ce titre se trouve au-dessus du TextField.
  // Le toucher permet de retirer le focus du champ de recherche.
  await tester.tap(
    find.text('Découvrir les groupes'),
  );

  await tester.pump();

  debugPrint('[GROUPES] Clavier fermé.');

  // ---------------------------------------------------------------
  // Le résultat est maintenant prêt à être sélectionné.
  // ---------------------------------------------------------------

  debugPrint(
    '[GROUPES] Recherche de la carte "$_targetGroupName".',
  );
}

/// Recherche une carte par son nom exact dans la liste complète.
///
/// Le défilement est effectué jusqu'à ce que le nom du groupe soit visible.
Future<void> _openExactGroupCard(
  WidgetTester tester,
  String groupName,
) async {
  debugPrint('');
  debugPrint('[GROUPES] Recherche de la carte "$groupName".');

  debugPrint('[GROUPES] Attente du chargement des cartes...');

  final groupNameFinder = find.text(
    groupName,
    skipOffstage: false,
  );

  await _waitFor(
    tester,
    groupNameFinder,
    description: 'carte du groupe "$groupName"',
  );

  debugPrint(
    '[GROUPES] Le texte "$groupName" est présent dans les widgets.',
  );

  final scrollablesFinder = find.byType(Scrollable);

  debugPrint(
    '[GROUPES] Nombre de Scrollable trouvés : '
    '${scrollablesFinder.evaluate().length}',
  );

  expect(
    scrollablesFinder,
    findsWidgets,
    reason: 'La page doit contenir au moins un Scrollable.',
  );

  final scrollableFinder = find.ancestor(
    of: groupNameFinder,
    matching: find.byType(Scrollable),
  );

  expect(
    scrollableFinder,
    findsWidgets,
    reason: 'La liste contenant "$groupName" doit être scrollable.',
  );

  debugPrint(
    '[GROUPES] Scrollable contenant "$groupName" identifié.',
  );

  debugPrint(
    '[GROUPES] Défilement jusqu’à "$groupName"...',
  );

  await tester.scrollUntilVisible(
    groupNameFinder,
    300,
    scrollable: scrollableFinder.first,
    maxScrolls: 30,
  );

  await tester.pumpAndSettle();

  expect(
    groupNameFinder,
    findsOneWidget,
    reason: 'Le groupe "$groupName" doit être visible.',
  );

  debugPrint(
    '[GROUPES] Carte "$groupName" trouvée et visible.',
  );

  await tester.tap(groupNameFinder);
  await tester.pump();

  debugPrint(
    '[GROUPES] Clic sur la carte "$groupName".',
  );
}

/// Ouvre la page publique de groupTest en passant par la recherche filtrée.
///
/// Utilisé pour le parcours du super-administrateur.
Future<void> _openTargetPublicGroup(
  WidgetTester tester,
) async {
  debugPrint('[GROUPES] Ouverture de la recherche.');

  await _openGroupSearch(tester);

  // Recherche du texte exact du groupe.
  final groupNameFinder = find.text(
    _targetGroupName,
    skipOffstage: false,
  );

  await _waitFor(
    tester,
    groupNameFinder,
    description: 'le nom du groupe dans les résultats',
  );

  debugPrint(
    '[GROUPES] Nombre de widgets contenant le nom du groupe : '
    '${groupNameFinder.evaluate().length}',
  );

  // On identifie les cartes qui contiennent le nom du groupe.
  final groupCardFinder = find.ancestor(
    of: groupNameFinder,
    matching: find.byType(Card),
  );

  debugPrint(
    '[GROUPES] Nombre de cartes contenant le nom du groupe : '
    '${groupCardFinder.evaluate().length}',
  );

  expect(
    groupCardFinder,
    findsWidgets,
    reason: 'Aucune carte contenant "$_targetGroupName" trouvée.',
  );

  // On clique sur la première carte correspondant au groupe.
  debugPrint(
    '[GROUPES] Clic sur la carte "$_targetGroupName".',
  );

  await tester.tap(groupCardFinder.first);
  await tester.pump();

  // Attendre que la page publique soit réellement ouverte.
  await _waitForPublicGroupPage(tester);

  debugPrint(
    '[GROUPES] Page publique de "$_targetGroupName" ouverte.',
  );
}

// ============================================================================
// DÉCONNEXION
// ============================================================================

Future<void> _logoutFromHome(
  WidgetTester tester,
) async {
  final popupMenu = find.byType(PopupMenuButton<String>);

  expect(
    popupMenu,
    findsOneWidget,
    reason: 'Le menu des paramètres doit être présent sur HomePage.',
  );

  debugPrint('[PARCOURS 1] Ouverture du menu des paramètres.');

  await tester.tap(popupMenu);
  await tester.pump();

  await _waitFor(
    tester,
    find.text('Se déconnecter'),
    description: 'l’option Se déconnecter',
  );

  await tester.tap(find.text('Se déconnecter'));
  await tester.pump();

  await _waitForLoginPage(tester);
}

// ============================================================================
// TEST PRINCIPAL
// ============================================================================

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('fr_FR');
  });

  testWidgets(
    'Parcours 1 - authentification, session, navigation et groupes',
    (tester) async {
      // =====================================================================
      // VÉRIFICATION DES PARAMÈTRES
      // =====================================================================

      expect(
        _userTestPassword,
        isNotEmpty,
        reason: 'Fournir TEST_USER_PASSWORD via --dart-define.',
      );

      expect(
        _adminGlobalExternePassword,
        isNotEmpty,
        reason:
            'Fournir TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD via --dart-define.',
      );

      // =====================================================================
      // INITIALISATION
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint('[PARCOURS 1] DÉBUT');
      debugPrint('[PARCOURS 1] Conditions initiales attendues :');
      debugPrint('  - aucune session locale ;');
      debugPrint('  - userTest : compte normal, aucun groupe accepté ;');
      debugPrint('  - groupTest : groupe existant ;');
      debugPrint('  - adminGlobalExterneTest : super-admin, non-membre ;');
      debugPrint('  - aucune mutation métier pendant le parcours.');
      debugPrint('============================================================');

      await tester.runAsync(
        () => AuthService().clear(),
      );

      ApiService().clearToken();

      addTearDown(() async {
        await AuthService().clear();
        ApiService().clearToken();
      });

      final tokenAtStart = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(
        tokenAtStart,
        isNull,
        reason: 'Le stockage sécurisé doit être vide au démarrage.',
      );

      await tester.pumpWidget(const MyApp());

      await _waitForLoginPage(tester);

      // =====================================================================
      // ÉTAPE 1 - UTILISATEUR INEXISTANT
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 1][ÉTAPE 1] Connexion avec un utilisateur inexistant.',
      );

      await _submitLogin(
        tester,
        pseudo: _userInexistantPseudo,
        password: 'mot-de-passe-invalide-pour-test',
      );

      await _waitFor(
        tester,
        find.textContaining('Login failed:'),
        description: 'le message de refus de connexion',
      );

      expect(find.text('Login'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));

      final tokenAfterUnknownUser = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(
        tokenAfterUnknownUser,
        isNull,
        reason: 'Un identifiant inexistant ne doit créer aucune session.',
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 1] OK : connexion refusée, '
        'page Login conservée, aucun token.',
      );

      // =====================================================================
      // ÉTAPE 2 - MAUVAIS MOT DE PASSE
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 1][ÉTAPE 2] Mot de passe incorrect pour userTest.',
      );

      await _submitLogin(
        tester,
        pseudo: _userTestPseudo,
        password: 'mot-de-passe-volontairement-incorrect',
      );

      await _waitFor(
        tester,
        find.textContaining('Login failed:'),
        description: 'le refus du mauvais mot de passe',
      );

      expect(find.text('Login'), findsOneWidget);

      final tokenAfterWrongPassword = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(
        tokenAfterWrongPassword,
        isNull,
        reason: 'Un mauvais mot de passe ne doit pas créer de session.',
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 2] OK : connexion refusée, aucun token.',
      );

      // =====================================================================
      // ÉTAPE 3 - CONNEXION NORMALE DE userTest
      // =====================================================================

      debugPrint('');
      debugPrint('[PARCOURS 1][ÉTAPE 3] Connexion normale de userTest.');

      await _submitLogin(
        tester,
        pseudo: _userTestPseudo,
        password: _userTestPassword,
      );

      await _waitForHomePage(tester);

      final userToken = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(
        userToken,
        isNotNull,
        reason: 'La connexion réussie doit enregistrer un token.',
      );

      expect(userToken, isNotEmpty);

      final userProfile = await _fetchMe(tester);

      expect(
        userProfile['pseudo']?.toString(),
        _userTestPseudo,
        reason: 'GET /me doit confirmer que le compte connecté est userTest.',
      );

      expect(
        userProfile['isSuperAdmin'],
        isNot(true),
        reason: 'userTest doit être un utilisateur normal.',
      );

      final expectedCredits =
          (userProfile['credits'] as num?)?.toInt() ?? 0;

      final creditsInAppBar = find.descendant(
        of: find.byType(AppBar),
        matching: find.text(expectedCredits.toString()),
      );

      await _waitFor(
        tester,
        creditsInAppBar,
        description: 'le solde de crédits de userTest dans l’AppBar',
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 3] OK : userTest connecté ; '
        'profil confirmé par /me ; crédits affichés = $expectedCredits.',
      );

      // =====================================================================
      // PRÉCONDITIONS MÉTIER
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 1][PRÉCONDITIONS] Vérification des données en base.',
      );

      final groupRows = await _fetchGroups(tester);

      final targetGroup = _findGroupByName(
        groupRows,
        _targetGroupName,
      );

      expect(
        targetGroup,
        isNotNull,
        reason: 'Le groupe groupTest doit exister dans la base de test.',
      );

      final groupId = int.tryParse(targetGroup!['id'].toString());

      expect(
        groupId,
        isNotNull,
        reason: 'groupTest doit posséder un identifiant numérique.',
      );

      final userId = int.tryParse(userProfile['id'].toString());

      expect(
        userId,
        isNotNull,
        reason: 'GET /me doit fournir l’identifiant de userTest.',
      );

      final userGroupsBeforeNavigation = await _fetchMyGroups(tester);

      expect(
        userGroupsBeforeNavigation,
        isEmpty,
        reason:
            'Précondition non respectée : userTest doit ne faire partie '
            'd’aucun groupe accepté.',
      );

      final membersBeforeNavigation = await _fetchMembers(tester);

      expect(
        _hasMembershipRow(
          members: membersBeforeNavigation,
          userId: userId!,
          groupId: groupId!,
        ),
        isFalse,
        reason:
            'Précondition non respectée : userTest possède déjà une ligne '
            'Members pour groupTest. Restaurer la fixture avant le test.',
      );

      debugPrint(
        '[PARCOURS 1][PRÉCONDITIONS] OK : groupTest id=$groupId ; '
        'userTest id=$userId ; aucun groupe accepté pour userTest.',
      );

      // =====================================================================
      // ÉTAPE 4 - PERSISTANCE DE SESSION
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 1][ÉTAPE 4] Remontage de MyApp avec stockage conservé.',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      ApiService().clearToken();

      await tester.pumpWidget(const MyApp());

      await _waitForHomePage(tester);

      final tokenAfterRemount = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(tokenAfterRemount, isNotNull);
      expect(tokenAfterRemount, isNotEmpty);

      final profileAfterRemount = await _fetchMe(tester);

      expect(
        profileAfterRemount['pseudo']?.toString(),
        _userTestPseudo,
        reason: 'La session restaurée doit toujours correspondre à userTest.',
      );

      expect(
        profileAfterRemount['isSuperAdmin'],
        isNot(true),
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 4] OK : session restaurée après remontage '
        'de MyApp et profil confirmé par /me.',
      );

      // =====================================================================
      // ÉTAPE 5 - NAVIGATION VERS LES CRÉDITS
      // =====================================================================

      debugPrint('');
      debugPrint('[PARCOURS 1][ÉTAPE 5] Ouverture de la page des crédits.');

      await _tapCreditsButton(tester);

      await _waitFor(
        tester,
        find.text('Acheter des crédits'),
        description: 'la page Acheter des crédits',
      );

      expect(
        find.textContaining('Choisissez votre mode de paiement'),
        findsOneWidget,
      );

      expect(
        find.text('Acheter des crédits par Stripe'),
        findsOneWidget,
      );

      await _tapBackButton(tester);

      await _waitForHomePage(tester);

      debugPrint(
        '[PARCOURS 1][ÉTAPE 5] OK : page des crédits consultée, '
        'retour à l’accueil, aucun paiement effectué.',
      );

      // =====================================================================
      // ÉTAPE 6 - MES GROUPES ET RECHERCHE DE groupTest
      // =====================================================================

      debugPrint('');
      debugPrint('[PARCOURS 1][ÉTAPE 6] Ouverture de Mes groupes.');

      await _tapBottomNavigationItem(tester, 'Groupes');

      await _waitFor(
        tester,
        find.text('Mes groupes'),
        description: 'la page Mes groupes',
      );

      await _waitFor(
        tester,
        find.text('Aucun groupe'),
        description: 'l’état vide de Mes groupes',
      );

      expect(
        find.text('Vous ne faites actuellement partie d’aucun groupe.'),
        findsOneWidget,
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 6] OK : état vide de Mes groupes affiché.',
      );

      // Retour à HomePage.
      await _tapBackButton(tester);

      await _waitForHomePage(tester);

      // Accès à la liste complète des groupes disponibles.
      await _tapBottomNavigationItem(tester, 'Recherche');

      await _waitFor(
        tester,
        find.text('Tous les groupes'),
        description: 'la liste des groupes disponibles',
      );

      debugPrint(
        '[GROUPES] Nombre de ListView : '
        '${find.byType(ListView).evaluate().length}',
      );

      debugPrint(
        '[GROUPES] Nombre de Scrollable : '
        '${find.byType(Scrollable).evaluate().length}',
      );

      // Recherche de la carte par son NOM EXACT.
      await _openExactGroupCard(tester, _targetGroupName);

      // Vérification complète de la page publique et du statut de userTest.
      await _verifyPublicGroupForNonMember(
        tester,
        accountPseudo: _userTestPseudo,
        groupId: groupId,
      );

      // Le bouton n'est volontairement jamais cliqué.
      // Aucune demande d'adhésion n'est créée.

      debugPrint(
        '[PARCOURS 1][ÉTAPE 6] OK : "$_targetGroupName" '
        '(id=$groupId) trouvé et ouvert ; '
        'userTest est non-membre ; aucune demande envoyée.',
      );

      // =====================================================================
      // ÉTAPE 7 - ADMINISTRATEUR GLOBAL NON-MEMBRE
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 1][ÉTAPE 7] Passage de userTest à '
        'adminGlobalExterneTest.',
      );

      await _tapBackButton(tester);

      await _waitForHomePage(tester);

      await _logoutFromHome(tester);

      final tokenAfterUserLogout = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(
        tokenAfterUserLogout,
        isNull,
        reason:
            'Le token de userTest doit être supprimé avant le second login.',
      );

      await _submitLogin(
        tester,
        pseudo: _adminGlobalExternePseudo,
        password: _adminGlobalExternePassword,
      );

      await _waitForHomePage(tester);

      final adminProfile = await _fetchMe(tester);

      expect(
        adminProfile['pseudo']?.toString(),
        _adminGlobalExternePseudo,
        reason:
            'GET /me doit confirmer le compte adminGlobalExterneTest.',
      );

      expect(
        adminProfile['isSuperAdmin'],
        isTrue,
        reason:
            'adminGlobalExterneTest doit être administrateur global.',
      );

      final adminId = int.tryParse(adminProfile['id'].toString());

      expect(adminId, isNotNull);

      final membersForAdmin = await _fetchMembers(tester);

      expect(
        _hasMembershipRow(
          members: membersForAdmin,
          userId: adminId!,
          groupId: groupId,
        ),
        isFalse,
        reason:
            'Précondition non respectée : adminGlobalExterneTest doit '
            'rester non-membre de groupTest.',
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 7] adminGlobalExterneTest confirmé '
        'super-admin et non-membre de groupTest.',
      );

      // Ouvrir groupTest depuis la recherche,
      // en utilisant exactement la même méthode qu'à l'étape 6.
      await _tapBottomNavigationItem(tester, 'Recherche');

      await _waitFor(
        tester,
        find.text('Tous les groupes'),
        description: 'la liste des groupes disponibles',
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 7] Recherche de "$_targetGroupName".',
      );

      await _openExactGroupCard(tester, _targetGroupName);


      // Vérifier le statut du super-admin comme pour userTest.
      await _verifyPublicGroupForNonMember(
        tester,
        accountPseudo: _adminGlobalExternePseudo,
        groupId: groupId,
      );

      // Un super-admin non-membre ne doit pas voir les outils de gestion
      // des demandes d'adhésion du groupe.
      expect(
        find.text('Demandes d’adhésion'),
        findsNothing,
      );

      expect(
        find.text('Accepter'),
        findsNothing,
      );

      expect(
        find.text('Refuser'),
        findsNothing,
      );

      debugPrint(
        '[PARCOURS 1][ÉTAPE 7] OK : aucune interface de consultation, '
        'd’acceptation ou de refus des demandes n’est exposée à ce '
        'super-admin non-membre dans la page publique actuelle.',
      );

      // =====================================================================
      // ÉTAPE 8 - DÉCONNEXION FINALE
      // =====================================================================

      debugPrint('');
      debugPrint('[PARCOURS 1][ÉTAPE 8] Déconnexion explicite.');

      await _tapBackButton(tester);

      await _waitForHomePage(tester);

      await _logoutFromHome(tester);

      final finalToken = await tester.runAsync(
        () => AuthService().getToken(),
      );

      final finalPseudo = await tester.runAsync(
        () => AuthService().getPseudo(),
      );

      final finalIsSuperAdmin = await tester.runAsync(
        () => AuthService().getIsSuperAdmin(),
      );

      expect(
        finalToken,
        isNull,
        reason: 'Le token doit être supprimé après la déconnexion.',
      );

      expect(
        finalPseudo,
        isNull,
        reason: 'Le pseudo doit être supprimé après la déconnexion.',
      );

      expect(
        finalIsSuperAdmin,
        isFalse,
        reason: 'Le statut super-admin doit être désactivé.',
      );

      expect(find.text('Login'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));

      debugPrint(
        '[PARCOURS 1][ÉTAPE 8] OK : retour à Login ; '
        'token, pseudo et indicateur super-admin supprimés.',
      );

      // =====================================================================
      // VÉRIFICATION FINALE
      // =====================================================================

      ApiService().clearToken();

      debugPrint('');
      debugPrint('============================================================');
      debugPrint('[PARCOURS 1] TEST TERMINÉ AVEC SUCCÈS');
      debugPrint('[PARCOURS 1] État final :');
      debugPrint('  - application sur Login ;');
      debugPrint('  - aucun token local ;');
      debugPrint('  - aucun header Authorization ;');
      debugPrint('  - données métier inchangées ;');
      debugPrint('  - aucune restauration SQL nécessaire.');
      debugPrint('============================================================');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
