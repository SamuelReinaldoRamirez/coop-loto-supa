// Parcours 3 vérifie un refus récent et une demande déjà expirée.
// prepare_parcours_3_test.sql prépare les deux utilisateurs.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:coop_loto_supa/main.dart' show MyApp;
import 'package:coop_loto_supa/services/api_service.dart';
import 'package:coop_loto_supa/services/auth_service.dart';
import 'parcours_test_support.dart' show dismissKeyboard;

const String _groupName = 'groupTest';
const String _userTest = 'userTest';
const String _expiredUserTest = 'userTestCooldownExpired';
const String _globalMemberTest = 'adminGlobalMembreTest';
const String _adminGroupTest = 'adminGroupeTest';

const String _userPassword = String.fromEnvironment('TEST_USER_PASSWORD');
const String _globalMemberPassword = String.fromEnvironment(
  'TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD',
);
const String _adminGroupPassword = String.fromEnvironment(
  'TEST_ADMIN_GROUPE_PASSWORD',
);

const Duration _uiPollInterval = Duration(milliseconds: 100);
const int _maxUiPolls = 200;

final ApiService _api = ApiService();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Parcours 3 - refus récent bloqué et refus expiré réactivé',
    _runTest,
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

Future<void> _runTest(WidgetTester tester) async {
  expect(
    _userPassword,
    isNotEmpty,
    reason: 'Fournir TEST_USER_PASSWORD via --dart-define.',
  );
  expect(
    _globalMemberPassword,
    isNotEmpty,
    reason: 'Fournir TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD via --dart-define.',
  );
  expect(
    _adminGroupPassword,
    isNotEmpty,
    reason: 'Fournir TEST_ADMIN_GROUPE_PASSWORD via --dart-define.',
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

  expect(
    startingRows,
    isEmpty,
    reason:
        'Avant le parcours, userTest ne doit avoir aucune ligne '
        'Members pour groupTest.',
  );
  await _createAndRejectRequest(tester, groupId: groupId);
  await _verifyCooldown(tester, groupId: groupId);

  await _switchAccount(tester, _expiredUserTest, _userPassword);
  final expiredRows = await _userGroupRows(tester, groupId, _expiredUserTest);
  expect(expiredRows, hasLength(1));
  expect(expiredRows.single['request_status'], 'rejected');
  final rejectedAt = _readDate(expiredRows.single['updated_at']);
  expect(
    DateTime.now().difference(rejectedAt),
    greaterThanOrEqualTo(const Duration(hours: 24)),
    reason: 'La demande de $_expiredUserTest doit dater de plus de 24 heures.',
  );
  await _verifyExpiredCooldown(
    tester,
    groupId: groupId,
    pseudo: _expiredUserTest,
  );

  await _verifyExistingMemberAndAdminCannotJoin(tester, groupId: groupId);

  debugPrint(
    '[PARCOURS 3] Test terminé. '
    'Les données métier doivent être restaurées par SQL.',
  );
  expect(userId, greaterThan(0));
}

Future<void> _createAndRejectRequest(
  WidgetTester tester, {
  required int groupId,
}) async {
  await _openPublicGroup(tester, groupId);
  await _scrollToGroupStatus(tester);

  await _waitFor(
    tester,
    find.text('Tu ne fais pas encore partie de ce groupe.'),
    'statut initial sans adhésion',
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
  final rejectButton = find.text('Refuser');
  await _waitFor(tester, rejectButton, 'action Refuser');
  await tester.ensureVisible(rejectButton);
  await tester.pumpAndSettle();
  await tester.tap(rejectButton);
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
}

Future<void> _verifyCooldown(
  WidgetTester tester, {
  required int groupId,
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

  await _refreshPublicGroupPage(tester);
  await _scrollToGroupStatus(tester);
  await _waitFor(
    tester,
    find.text('Ta demande précédente a été refusée.'),
    'refus toujours présent après actualisation',
  );

  final firstError = await _expectCooldownRejection(tester, groupId);
  final firstRemaining = _remainingSecondsInError(firstError);
  final expectedRemainingAtResponse = _remainingSeconds(rejectedAt);
  expect(firstRemaining, greaterThan(0));
  expect(
    (firstRemaining - expectedRemainingAtResponse).abs(),
    lessThanOrEqualTo(5),
    reason: 'Le délai annoncé par le backend doit correspondre à updated_at.',
  );
  expect(
    await _userGroupRows(tester, groupId, _userTest),
    hasLength(1),
    reason: 'La tentative immédiate ne doit créer aucune nouvelle demande.',
  );

  debugPrint('[PARCOURS 3] Refus récent bloqué pendant 24 heures.');
}

Future<void> _verifyExpiredCooldown(
  WidgetTester tester, {
  required int groupId,
  required String pseudo,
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

  final beforeRows = await _userGroupRows(tester, groupId, pseudo);
  expect(beforeRows, hasLength(1));
  expect(beforeRows.single['request_status'], 'rejected');
  final requestId = _toInt(beforeRows.single['id']);

  await tester.tap(find.text('Renvoyer une demande'));
  await _waitFor(
    tester,
    find.text('Ta demande est en cours de traitement.'),
    'nouvelle demande en attente',
  );

  final afterRows = await _waitForMemberStatus(
    tester,
    groupId: groupId,
    pseudo: pseudo,
    status: 'pending',
  );
  expect(
    afterRows,
    hasLength(1),
    reason: 'Le backend réactive la ligne de refus existante.',
  );
  expect(
    _toInt(afterRows.single['id']),
    requestId,
    reason: 'La demande expire en réutilisant la ligne Members existante.',
  );
  expect(
    afterRows.single['request_status'],
    'pending',
    reason: 'Après 24 heures, la demande doit redevenir pending.',
  );
}

Future<void> _verifyExistingMemberAndAdminCannotJoin(
  WidgetTester tester, {
  required int groupId,
}) async {
  for (final account in [
    (_globalMemberTest, _globalMemberPassword, 'membre simple du groupe'),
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
  final result = await tester.runAsync<dynamic>(() async {
    try {
      return await _api.requestToJoinGroup(groupId);
    } on DioException catch (error) {
      return error;
    }
  });

  if (result is DioException) {
    final response = result.response;
    expect(response?.statusCode, 409);
    if (response == null || response.data == null) {
      throw TestFailure('La réponse 409 doit inclure le détail du cooldown.');
    }
    return response.data;
  }

  if (result == null) {
    throw StateError('La tentative de demande a retourné null.');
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
  expect(search, findsOneWidget);
  await tester.enterText(search, _groupName);
  await dismissKeyboard(tester);

  final groupResult = find.text('Groupe #$groupId');
  final scrollables = find.ancestor(
    of: find.text('Tous les groupes'),
    matching: find.byType(Scrollable),
  );
  expect(scrollables, findsWidgets);
  await tester.scrollUntilVisible(
    groupResult,
    300,
    scrollable: scrollables.last,
    maxScrolls: 30,
  );
  expect(groupResult, findsOneWidget);
  await tester.tap(groupResult);
  await tester.pumpAndSettle();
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
  final groupFinder = find.widgetWithText(Card, _groupName);
  await _waitFor(tester, groupFinder, 'carte de $_groupName');
  expect(groupFinder, findsOneWidget);
  final groupTitle = find.descendant(
    of: groupFinder,
    matching: find.text(_groupName),
  );
  expect(groupTitle, findsOneWidget);
  final scrollable = find.ancestor(
    of: groupTitle,
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(
    groupTitle,
    300,
    scrollable: scrollable.first,
    maxScrolls: 30,
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(groupTitle);
  await tester.pumpAndSettle();
  await tester.tap(groupTitle);
  await tester.pumpAndSettle();
  await _waitFor(tester, find.text('Membres du groupe'), 'membres du groupe');

  final pendingHeading = find.text('Demandes en attente', skipOffstage: false);
  final scrollables = find.byType(Scrollable);
  expect(
    scrollables,
    findsWidgets,
    reason: 'La page du groupe doit pouvoir défiler.',
  );
  await tester.scrollUntilVisible(
    pendingHeading,
    300,
    scrollable: scrollables.last,
    maxScrolls: 30,
  );
  await tester.pumpAndSettle();
  await _waitFor(
    tester,
    find.text('Demandes en attente'),
    'demandes en attente',
  );

  final requestFinder = find.text(_userTest, skipOffstage: false);
  await _waitFor(tester, requestFinder, 'demande de userTest');
  await tester.ensureVisible(requestFinder);
  await tester.pumpAndSettle();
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
  final popupMenu = find.byType(PopupMenuButton<String>);
  expect(popupMenu, findsOneWidget);
  await tester.tap(popupMenu);
  await tester.pumpAndSettle();

  final logoutAction = find.text('Se déconnecter');
  await _waitFor(tester, logoutAction, 'Se déconnecter');
  await tester.tap(logoutAction);
  await tester.pumpAndSettle();
  await _waitFor(tester, find.text('Login'), 'page Login');

  final token = await tester.runAsync(() => AuthService().getToken());
  expect(token, isNull, reason: 'La déconnexion doit supprimer le token.');

  _api.clearToken();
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
  await dismissKeyboard(tester);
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

Future<List<dynamic>> _fetchMembers(WidgetTester tester) =>
    _runApi(tester, () => _api.fetchMembers());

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
  final members = await _fetchMembers(tester);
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
