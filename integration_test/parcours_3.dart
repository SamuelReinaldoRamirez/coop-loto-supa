// // Le test est créé dans parcours_3_refus_cooldown_test.dart.

// // Il couvre la création et le refus d’une demande, l’identité de l’administrateur dans les données renvoyées par l’API, la persistance du refus après actualisation, les tentatives bloquées par le cooldown, puis les vérifications pour membreTest et adminGroupeTest.

// // L’expiration est testée en deux exécutions : le code actuel n’a pas d’horloge contrôlable. La première exécution crée le refus et vérifie le cooldown; une mise à jour SQL vieillit ensuite Members.updated_at; la seconde vérifie qu’une nouvelle demande distincte peut être créée. La fiche publique affiche le refus et le compte à rebours, mais pas le nom de l’administrateur; le test vérifie donc cette identité via l’API.

// // SQL — préparation initiale
// // À exécuter avant la première phase. Ce script vérifie les comptes et les rôles, puis supprime uniquement les lignes de userTest pour groupTest.

// BEGIN;

// DO $$
// DECLARE
//     user_test_id BIGINT;
//     member_test_id BIGINT;
//     admin_group_test_id BIGINT;
//     group_test_id BIGINT;
// BEGIN
//     SELECT id INTO user_test_id
//     FROM public."Users"
//     WHERE pseudo = 'userTest';

//     SELECT id INTO member_test_id
//     FROM public."Users"
//     WHERE pseudo = 'membreTest';

//     SELECT id INTO admin_group_test_id
//     FROM public."Users"
//     WHERE pseudo = 'adminGroupeTest';

//     SELECT id INTO group_test_id
//     FROM public."Groups"
//     WHERE name = 'groupTest';

//     IF user_test_id IS NULL OR member_test_id IS NULL
//        OR admin_group_test_id IS NULL OR group_test_id IS NULL THEN
//         RAISE EXCEPTION
//             'Préparation impossible : un compte de test ou groupTest est introuvable.';
//     END IF;

//     IF NOT EXISTS (
//         SELECT 1
//         FROM public."Members"
//         WHERE "user" = member_test_id
//           AND "group" = group_test_id
//           AND request_status = 'accepted'
//           AND "adminStatus" IS DISTINCT FROM 'accepted'
//     ) THEN
//         RAISE EXCEPTION
//             'membreTest doit être membre simple accepté de groupTest.';
//     END IF;

//     IF NOT EXISTS (
//         SELECT 1
//         FROM public."Members"
//         WHERE "user" = admin_group_test_id
//           AND "group" = group_test_id
//           AND request_status = 'accepted'
//           AND "adminStatus" = 'accepted'
//     ) THEN
//         RAISE EXCEPTION
//             'adminGroupeTest doit être administrateur accepté de groupTest.';
//     END IF;
// END $$;

// DELETE FROM public."Members" AS m
// USING public."Users" AS u, public."Groups" AS g
// WHERE m."user" = u.id
//   AND m."group" = g.id
//   AND u.pseudo = 'userTest'
//   AND g.name = 'groupTest';

// DO $$
// DECLARE
//     user_test_id BIGINT;
//     group_test_id BIGINT;
// BEGIN
//     SELECT id INTO user_test_id
//     FROM public."Users"
//     WHERE pseudo = 'userTest';

//     SELECT id INTO group_test_id
//     FROM public."Groups"
//     WHERE name = 'groupTest';

//     IF EXISTS (
//         SELECT 1
//         FROM public."Members"
//         WHERE "user" = user_test_id
//           AND "group" = group_test_id
//     ) THEN
//         RAISE EXCEPTION
//             'userTest possède encore une ligne Members pour groupTest.';
//     END IF;
// END $$;

// COMMIT;

// // Exécution
// // Fournissez les mots de passe via les --dart-define habituels, avec en plus TEST_MEMBER_PASSWORD.

// flutter test integration_test\parcours_3_refus_cooldown_test.dart `
//   --dart-define=TEST_USER_PASSWORD=<...> `
//   --dart-define=TEST_MEMBER_PASSWORD=<...> `
//   --dart-define=TEST_ADMIN_GROUPE_PASSWORD=<...> `
//   --dart-define=TEST_PARCOURS3_PHASE=refus

// // SQL — simuler l’expiration
// // Après la phase refus, exécutez ce script sans relancer la préparation initiale :
// BEGIN;

// DO $$
// DECLARE
//     user_test_id BIGINT;
//     group_test_id BIGINT;
//     rejected_count INTEGER;
// BEGIN
//     SELECT id INTO user_test_id
//     FROM public."Users"
//     WHERE pseudo = 'userTest';

//     SELECT id INTO group_test_id
//     FROM public."Groups"
//     WHERE name = 'groupTest';

//     SELECT COUNT(*) INTO rejected_count
//     FROM public."Members"
//     WHERE "user" = user_test_id
//       AND "group" = group_test_id
//       AND request_status = 'rejected';

//     IF rejected_count <> 1 THEN
//         RAISE EXCEPTION
//             'Une seule demande refusée est attendue; trouvé : %.',
//             rejected_count;
//     END IF;
// END $$;

// UPDATE public."Members" AS m
// SET updated_at = NOW() - INTERVAL '25 hours'
// FROM public."Users" AS u, public."Groups" AS g
// WHERE m."user" = u.id
//   AND m."group" = g.id
//   AND u.pseudo = 'userTest'
//   AND g.name = 'groupTest'
//   AND m.request_status = 'rejected';

// COMMIT;

// // Relancez ensuite avec TEST_PARCOURS3_PHASE=expiration. Après les deux phases, nettoyez les demandes de test avec le même DELETE ciblant userTest et groupTest du script initial. Dans le code consulté, le cooldown est calculé à partir de Members.updated_at; si le backend possède une table de cooldown distincte, il faudra également supprimer sa ligne de test.

// // Validation : dart analyze ne signale aucun problème. Le test d’intégration n’a pas été exécuté, car il nécessite les comptes, le backend et les manipulations SQL décrites ci-dessus. Aucun redémarrage Flutter n’était possible : aucune application n’était connectée au DTD.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:coop_loto_supa/main.dart' show MyApp;
import 'package:coop_loto_supa/services/api_service.dart';
import 'package:coop_loto_supa/services/auth_service.dart';

const String _groupName = 'groupTest';
const String _userTest = 'userTest';
const String _memberTest = 'membreTest';
const String _adminGroupTest = 'adminGroupeTest';

const String _userPassword = String.fromEnvironment('TEST_USER_PASSWORD');
const String _memberPassword = String.fromEnvironment('TEST_MEMBER_PASSWORD');
const String _adminGroupPassword = String.fromEnvironment(
  'TEST_ADMIN_GROUPE_PASSWORD',
);
const String _phase = String.fromEnvironment(
  'TEST_PARCOURS3_PHASE',
  defaultValue: 'refus',
);

const Duration _uiPollInterval = Duration(milliseconds: 100);
const int _maxUiPolls = 200;

final ApiService _api = ApiService();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Parcours 3 - refus d’adhésion et cooldown de 24 heures', (
    tester,
  ) async {
    expect(
      _userPassword,
      isNotEmpty,
      reason: 'Fournir TEST_USER_PASSWORD via --dart-define.',
    );
    expect(
      _memberPassword,
      isNotEmpty,
      reason: 'Fournir TEST_MEMBER_PASSWORD via --dart-define.',
    );
    expect(
      _adminGroupPassword,
      isNotEmpty,
      reason: 'Fournir TEST_ADMIN_GROUPE_PASSWORD via --dart-define.',
    );
    expect(
      _phase,
      anyOf('refus', 'expiration'),
      reason: 'TEST_PARCOURS3_PHASE doit valoir refus ou expiration.',
    );

    await tester.runAsync(() => AuthService().clear());
    _api.clearToken();
    addTearDown(() async {
      await AuthService().clear();
      _api.clearToken();
    });

    await tester.pumpWidget(const MyApp());
    await _waitFor(tester, find.text('Login'), 'page Login');

    final groups = await _fetchGroups(tester);
    final group = _findGroupByName(groups, _groupName);
    final groupId = _toInt(group['id'] ?? group['group_id']);

    await _login(tester, _userTest, _userPassword);
    final userProfile = await _fetchMe(tester);
    final userId = _toInt(userProfile['id']);
    expect(userProfile['pseudo']?.toString(), _userTest);
    expect(userProfile['isSuperAdmin'], isNot(true));

    final startingRows = await _userGroupRows(tester, groupId, _userTest);

    if (_phase == 'refus') {
      expect(
        startingRows,
        isEmpty,
        reason:
            'Avant le parcours, userTest ne doit avoir aucune ligne '
            'Members pour groupTest.',
      );
      final adminId = await _createAndRejectRequest(tester, groupId: groupId);
      await _verifyCooldown(tester, groupId: groupId, adminId: adminId);
    } else {
      expect(
        startingRows.length,
        1,
        reason:
            'La phase expiration attend une demande refusée préparée '
            'par SQL.',
      );
      expect(startingRows.single['request_status'], 'rejected');
      final rejectedAt = _readDate(startingRows.single['updated_at']);
      expect(
        DateTime.now().difference(rejectedAt).inHours,
        greaterThanOrEqualTo(24),
        reason:
            'Pour simuler la fin du délai, updated_at doit dater '
            'd’au moins 24 heures.',
      );
      await _verifyExpiredCooldown(tester, groupId: groupId);
    }

    await _verifyExistingMemberAndAdminCannotJoin(tester, groupId: groupId);

    debugPrint(
      '[PARCOURS 3] Phase $_phase terminée. '
      'Les données métier doivent être restaurées par SQL.',
    );
    expect(userId, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 8)));
}

Future<int> _createAndRejectRequest(
  WidgetTester tester, {
  required int groupId,
}) async {
  await _openPublicGroup(tester, groupId);
  await _scrollToGroupStatus(tester);

  expect(
    find.text('Tu ne fais pas encore partie de ce groupe.'),
    findsOneWidget,
  );
  await tester.tap(find.text('Demander à rejoindre le groupe'));
  await _waitFor(
    tester,
    find.text('Ta demande est en cours de traitement.'),
    'demande en attente',
  );

  final pendingRows = await _waitForMemberStatus(
    tester,
    groupId: groupId,
    pseudo: _userTest,
    status: 'pending',
  );
  expect(pendingRows.length, 1);
  expect(pendingRows.single['request_status'], 'pending');

  await _switchAccount(tester, _adminGroupTest, _adminGroupPassword);
  final adminProfile = await _fetchMe(tester);
  final adminId = _toInt(adminProfile['id']);
  expect(adminProfile['pseudo']?.toString(), _adminGroupTest);

  final adminRows = await _fetchGroupMembers(tester, groupId);
  final adminMembership = _rowsForPseudo(
    adminRows,
    _adminGroupTest,
  ).where((row) => _toInt(row['group']) == groupId).toList();
  expect(adminMembership, hasLength(1));
  expect(adminMembership.single['request_status'], 'accepted');
  expect(adminMembership.single['adminStatus'], 'accepted');

  await _openMyGroup(tester);
  await _waitFor(tester, find.text(_userTest), 'demande de userTest');
  await _waitFor(tester, find.text('Refuser'), 'action Refuser');
  await tester.tap(find.text('Refuser'));
  await _waitFor(
    tester,
    find.text('Demande refusée.'),
    'confirmation du refus',
  );

  final rejectedRows = await _waitForMemberStatus(
    tester,
    groupId: groupId,
    pseudo: _userTest,
    status: 'rejected',
  );
  expect(rejectedRows, hasLength(1));
  _verifyRejectionActor(rejectedRows.single, adminId);
  expect(
    _rowsForPseudo(rejectedRows, _userTest).single['request_status'],
    'rejected',
  );
  expect(
    find.text(_userTest),
    findsNothing,
    reason: 'La demande refusée ne doit plus apparaître comme pending.',
  );
  expect(find.text('Refuser'), findsNothing);

  final members = await _fetchGroupMembers(tester, groupId);
  expect(
    _rowsForPseudo(
      members,
      _userTest,
    ).where((row) => row['request_status'] == 'accepted'),
    isEmpty,
    reason: 'Le refus ne doit pas rendre userTest membre.',
  );
  debugPrint(
    '[PARCOURS 3] Refus enregistré par adminGroupeTest '
    '(ID=$adminId), sans adhésion de userTest.',
  );
  return adminId;
}

Future<void> _verifyCooldown(
  WidgetTester tester, {
  required int groupId,
  required int adminId,
}) async {
  await _switchAccount(tester, _userTest, _userPassword);
  await _openPublicGroup(tester, groupId);
  await _scrollToGroupStatus(tester);

  await _waitFor(
    tester,
    find.text('Ta demande précédente a été refusée.'),
    'état refusé visible après reconnexion',
  );
  await _waitFor(
    tester,
    find.text('Tu pourras renvoyer une demande dans :'),
    'message de cooldown',
  );
  await _waitFor(
    tester,
    find.textContaining('Nouvelle demande dans'),
    'bouton désactivé avec compte à rebours',
  );

  final rejectedRows = await _userGroupRows(tester, groupId, _userTest);
  expect(rejectedRows, hasLength(1));
  expect(rejectedRows.single['request_status'], 'rejected');
  final rejectedAt = _readDate(rejectedRows.single['updated_at']);
  final expectedRemaining = _remainingSeconds(rejectedAt);
  expect(expectedRemaining, inInclusiveRange(1, 24 * 60 * 60));
  _verifyRejectionActor(rejectedRows.single, adminId);

  await _refreshPublicGroupPage(tester);
  await _scrollToGroupStatus(tester);
  await _waitFor(
    tester,
    find.text('Ta demande précédente a été refusée.'),
    'refus toujours présent après actualisation',
  );

  final firstError = await _expectCooldownRejection(tester, groupId);
  final firstRemaining = _remainingSecondsInError(firstError);
  expect(firstRemaining, greaterThan(0));
  expect(
    (firstRemaining - expectedRemaining).abs(),
    lessThanOrEqualTo(5),
    reason: 'Le délai annoncé par le backend doit correspondre à updated_at.',
  );
  expect(
    await _userGroupRows(tester, groupId, _userTest),
    hasLength(1),
    reason: 'La tentative immédiate ne doit créer aucune nouvelle demande.',
  );

  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
  final secondError = await _expectCooldownRejection(tester, groupId);
  final secondRemaining = _remainingSecondsInError(secondError);
  expect(secondRemaining, greaterThan(0));
  expect(
    secondRemaining,
    lessThanOrEqualTo(firstRemaining),
    reason: 'Le compte à rebours doit diminuer avec le temps.',
  );
  expect(
    await _userGroupRows(tester, groupId, _userTest),
    hasLength(1),
    reason:
        'Une seconde tentative pendant le délai ne doit pas créer de doublon.',
  );

  debugPrint(
    '[PARCOURS 3] Cooldown vérifié deux fois à quelques secondes '
    'd’intervalle, sans attendre réellement 24 heures.',
  );
}

Future<void> _verifyExpiredCooldown(
  WidgetTester tester, {
  required int groupId,
}) async {
  await _openPublicGroup(tester, groupId);
  await _scrollToGroupStatus(tester);

  await _waitFor(
    tester,
    find.text('Ta demande précédente a été refusée.'),
    'état refusé conservé après expiration',
  );
  expect(find.text('Tu pourras renvoyer une demande dans :'), findsNothing);
  await _waitFor(
    tester,
    find.text('Renvoyer une demande'),
    'bouton de nouvelle demande après expiration',
  );

  final beforeRows = await _userGroupRows(tester, groupId, _userTest);
  expect(beforeRows, hasLength(1));
  expect(beforeRows.single['request_status'], 'rejected');
  final previousRequestId = _toInt(beforeRows.single['id']);

  await tester.tap(find.text('Renvoyer une demande'));
  await _waitFor(
    tester,
    find.text('Ta demande est en cours de traitement.'),
    'nouvelle demande en attente',
  );

  final afterRows = await _waitForMemberStatus(
    tester,
    groupId: groupId,
    pseudo: _userTest,
    status: 'pending',
  );
  expect(afterRows, hasLength(2));
  final oldRequest = afterRows.firstWhere(
    (row) => _toInt(row['id']) == previousRequestId,
  );
  final newRequests = afterRows
      .where((row) => _toInt(row['id']) != previousRequestId)
      .toList();
  expect(oldRequest['request_status'], 'rejected');
  expect(newRequests, hasLength(1));
  expect(newRequests.single['request_status'], 'pending');
  expect(
    _toInt(newRequests.single['id']),
    isNot(previousRequestId),
    reason: 'La nouvelle demande doit être distincte du refus précédent.',
  );
}

Future<void> _verifyExistingMemberAndAdminCannotJoin(
  WidgetTester tester, {
  required int groupId,
}) async {
  for (final account in [
    (_memberTest, _memberPassword, 'membre simple'),
    (_adminGroupTest, _adminGroupPassword, 'administrateur du groupe'),
  ]) {
    final (pseudo, password, description) = account;
    await _switchAccount(tester, pseudo, password);

    final beforeRows = await _fetchGroupMembers(tester, groupId);
    final membership = _rowsForPseudo(
      beforeRows,
      pseudo,
    ).where((row) => _toInt(row['group']) == groupId).toList();
    expect(membership, hasLength(1));
    expect(membership.single['request_status'], 'accepted');
    expect(
      pseudo != _adminGroupTest ||
          membership.single['adminStatus'] == 'accepted',
      isTrue,
      reason: 'adminGroupeTest doit conserver son rôle administrateur.',
    );

    await _openPublicGroup(tester, groupId);
    await _scrollToGroupStatus(tester);
    await _waitFor(
      tester,
      find.text('Tu es déjà membre de ce groupe.'),
      'statut de $description',
    );
    expect(find.text('Demander à rejoindre le groupe'), findsNothing);
    expect(find.text('Tu es déjà membre'), findsOneWidget);
    await tester.tap(find.text('Tu es déjà membre'));

    final error = await _expectJoinBlocked(tester, groupId);
    expect(error, isNotNull);

    final afterRows = await _fetchGroupMembers(tester, groupId);
    final afterMembership = _rowsForPseudo(
      afterRows,
      pseudo,
    ).where((row) => _toInt(row['group']) == groupId).toList();
    expect(afterMembership, hasLength(1));
    expect(afterMembership.single['request_status'], 'accepted');
  }
}

Future<dynamic> _expectCooldownRejection(
  WidgetTester tester,
  int groupId,
) async {
  final error = await _expectJoinBlocked(tester, groupId);
  final seconds = _remainingSecondsInError(error);
  expect(seconds, inInclusiveRange(1, 24 * 60 * 60));
  final message = _errorMessage(error).toLowerCase();
  expect(
    message,
    anyOf(
      contains('refus'),
      contains('délai'),
      contains('delai'),
      contains('attendre'),
      contains('heure'),
    ),
    reason: 'Le backend doit expliquer pourquoi la demande est bloquée.',
  );
  return error;
}

Future<dynamic> _expectJoinBlocked(WidgetTester tester, int groupId) async {
  try {
    await _runApi(tester, () => _api.requestToJoinGroup(groupId));
  } on DioException catch (error) {
    expect(error.response?.statusCode, 409);
    return error.response?.data;
  }
  fail('Le backend aurait dû bloquer la demande pour groupId=$groupId.');
}

int _remainingSecondsInError(dynamic error) {
  final detail = error is Map ? error['detail'] : null;
  final value = error is Map
      ? error['remaining_seconds'] ??
            (detail is Map ? detail['remaining_seconds'] : null)
      : null;
  final seconds = int.tryParse(value?.toString() ?? '');
  if (seconds == null) {
    throw TestFailure(
      'La réponse de cooldown doit inclure remaining_seconds. '
      'Réponse reçue : $error',
    );
  }
  return seconds;
}

String _errorMessage(dynamic error) {
  if (error is Map) {
    final message = error['message'] ?? error['detail'];
    if (message is Map) {
      return (message['message'] ?? message['detail'] ?? '').toString();
    }
    return message?.toString() ?? '';
  }
  return error?.toString() ?? '';
}

void _verifyRejectionActor(Map<String, dynamic> request, int expectedAdminId) {
  const keys = [
    'rejected_by',
    'rejectedBy',
    'rejected_by_id',
    'rejectedById',
    'refused_by',
    'refusedBy',
    'refused_by_id',
    'refusedById',
    'action_by',
    'actionBy',
  ];

  for (final key in keys) {
    final value = request[key];
    if (value == null) continue;
    if (value is Map) {
      if (value['id'] != null) {
        expect(_toInt(value['id']), expectedAdminId);
      } else {
        expect(value['pseudo']?.toString(), _adminGroupTest);
      }
    } else if (int.tryParse(value.toString()) != null) {
      expect(_toInt(value), expectedAdminId);
    } else {
      expect(value.toString(), _adminGroupTest);
    }
    return;
  }

  throw TestFailure(
    'Aucun champ d’auteur du refus trouvé dans la réponse /members. '
    'Clés disponibles : ${request.keys.toList()}',
  );
}

Future<void> _refreshPublicGroupPage(WidgetTester tester) async {
  final list = find.byType(ListView);
  expect(list, findsOneWidget);
  await tester.drag(list, const Offset(0, 700));
  await tester.pumpAndSettle();
}

Future<void> _openPublicGroup(WidgetTester tester, int groupId) async {
  await _tapBottomNavigationItem(tester, 'Recherche');
  await _waitFor(tester, find.text('Tous les groupes'), 'liste des groupes');
  final search = find.byType(TextField);
  await _waitFor(tester, search, 'champ de recherche');
  await tester.enterText(search, _groupName);
  await tester.pump();
  final groupFinder = find.text(_groupName, skipOffstage: false);
  await _waitFor(tester, groupFinder, _groupName);
  await tester.tap(find.text('Découvrir les groupes'));
  await tester.pump();

  final scrollable = find.ancestor(
    of: groupFinder,
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(
    groupFinder,
    300,
    scrollable: scrollable.first,
    maxScrolls: 30,
  );
  await tester.tap(groupFinder);
  await tester.pump();
  await _waitFor(
    tester,
    find.text('Présentation du groupe'),
    'fiche publique de groupTest (id=$groupId)',
  );
  await _waitFor(
    tester,
    find.text('Groupe #$groupId'),
    'identifiant du groupe',
  );
}

Future<void> _openMyGroup(WidgetTester tester) async {
  await _tapBottomNavigationItem(tester, 'Groupes');
  await _waitFor(tester, find.text('Mes groupes'), 'Mes groupes');
  final groupFinder = find.text(_groupName, skipOffstage: false);
  await _waitFor(tester, groupFinder, _groupName);
  final scrollable = find.ancestor(
    of: groupFinder,
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(
    groupFinder,
    300,
    scrollable: scrollable.first,
    maxScrolls: 30,
  );
  await tester.tap(groupFinder);
  await tester.pump();
  await _waitFor(tester, find.text('Membres du groupe'), 'membres du groupe');
  await _waitFor(
    tester,
    find.text('Demandes en attente'),
    'demandes en attente',
  );
}

Future<void> _scrollToGroupStatus(WidgetTester tester) async {
  final status = find.text('Ton statut', skipOffstage: false);
  final scrollables = find.byType(Scrollable);
  await tester.scrollUntilVisible(
    status,
    300,
    scrollable: scrollables.last,
    maxScrolls: 30,
  );
  await tester.pumpAndSettle();
}

Future<void> _tapBottomNavigationItem(WidgetTester tester, String label) async {
  final item = find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );
  await _waitFor(tester, item, 'onglet $label');
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> _switchAccount(
  WidgetTester tester,
  String pseudo,
  String password,
) async {
  await _returnHome(tester);
  await _waitForHomePage(tester);
  await tester.tap(find.byType(PopupMenuButton<String>));
  await _waitFor(tester, find.text('Se déconnecter'), 'Se déconnecter');
  await tester.tap(find.text('Se déconnecter'));
  await _waitFor(tester, find.text('Login'), 'page Login');
  await _login(tester, pseudo, password);
}

Future<void> _returnHome(WidgetTester tester) async {
  final home = find.textContaining('Coop Loto', findRichText: true);
  for (var attempt = 0; attempt < 5; attempt++) {
    if (home.evaluate().isNotEmpty) return;
    final back = find.descendant(
      of: find.byType(AppBar),
      matching: find.byIcon(Icons.arrow_back),
    );
    if (back.evaluate().isEmpty) {
      throw TestFailure('Impossible de revenir à la page d’accueil.');
    }
    await tester.tap(back.first);
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
  }
  await _waitForHomePage(tester);
}

Future<void> _login(WidgetTester tester, String pseudo, String password) async {
  await _waitFor(tester, find.text('Se connecter'), 'bouton Se connecter');
  final fields = find.byType(TextField);
  expect(fields, findsNWidgets(2));
  await tester.enterText(fields.at(0), pseudo);
  await tester.enterText(fields.at(1), password);
  await tester.tap(find.text('Se connecter'));
  await tester.pump();
  await _waitForHomePage(tester);
  expect((await _fetchMe(tester))['pseudo']?.toString(), pseudo);
}

Future<void> _waitForHomePage(WidgetTester tester) {
  return _waitFor(
    tester,
    find.textContaining('Coop Loto', findRichText: true),
    'page d’accueil',
  );
}

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder,
  String description,
) async {
  for (var attempt = 0; attempt < _maxUiPolls; attempt++) {
    await tester.pump(_uiPollInterval);
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(() => Future<void>.delayed(_uiPollInterval));
  }
  expect(
    finder,
    findsOneWidget,
    reason: 'Délai dépassé en attendant $description.',
  );
}

Future<T> _runApi<T>(WidgetTester tester, Future<T> Function() action) async {
  final result = await tester.runAsync<T>(action);
  if (result == null) throw StateError('Un appel API a retourné null.');
  return result;
}

Future<Map<String, dynamic>> _fetchMe(WidgetTester tester) =>
    _runApi(tester, () => _api.fetchMe());

Future<List<dynamic>> _fetchGroups(WidgetTester tester) =>
    _runApi(tester, () => _api.fetchGroups());

Future<List<dynamic>> _fetchGroupMembers(
  WidgetTester tester,
  int groupId,
) async {
  final members = await _runApi(tester, () => _api.fetchGroupMembers(groupId));
  return members.map((member) {
    if (member is! Map) return member;
    final normalized = Map<String, dynamic>.from(member);
    normalized['id'] ??= normalized['member_id'];
    normalized['group'] ??= normalized['group_id'];
    normalized['user'] ??= normalized['user_id'];
    return normalized;
  }).toList();
}

Future<List<Map<String, dynamic>>> _userGroupRows(
  WidgetTester tester,
  int groupId,
  String pseudo,
) async {
  final members = await _fetchGroupMembers(tester, groupId);
  return _rowsForPseudo(
    members,
    pseudo,
  ).where((row) => _toInt(row['group']) == groupId).toList();
}

Future<List<dynamic>> _waitForMemberStatus(
  WidgetTester tester, {
  required int groupId,
  required String pseudo,
  required String status,
}) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    final members = await _fetchGroupMembers(tester, groupId);
    final rows = _rowsForPseudo(
      members,
      pseudo,
    ).where((row) => _toInt(row['group']) == groupId).toList();
    if (rows.any((row) => row['request_status'] == status)) {
      return rows;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
  }
  throw TestFailure(
    'Le backend n’a pas enregistré le statut $status pour $pseudo.',
  );
}

Map<String, dynamic> _findGroupByName(List<dynamic> groups, String name) {
  for (final item in groups) {
    if (item is Map && item['name']?.toString() == name) {
      return Map<String, dynamic>.from(item);
    }
  }
  throw TestFailure('Groupe "$name" introuvable.');
}

List<Map<String, dynamic>> _rowsForPseudo(
  List<dynamic> members,
  String pseudo,
) => members
    .whereType<Map>()
    .map((row) => Map<String, dynamic>.from(row))
    .where((row) => row['pseudo']?.toString() == pseudo)
    .toList();

int _toInt(dynamic value) {
  final result = value is num ? value.toInt() : int.tryParse('$value');
  if (result == null) {
    throw TestFailure('Identifiant numérique invalide : $value.');
  }
  return result;
}

DateTime _readDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) {
    throw TestFailure('Date updated_at invalide : $value.');
  }
  return date.toLocal();
}

int _remainingSeconds(DateTime rejectedAt) {
  final remaining = rejectedAt
      .add(const Duration(hours: 24))
      .difference(DateTime.now())
      .inSeconds;
  return remaining > 0 ? remaining : 0;
}
