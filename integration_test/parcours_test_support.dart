import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coop_loto_supa/main.dart' show MyApp;
import 'package:coop_loto_supa/services/api_service.dart';
import 'package:coop_loto_supa/services/auth_service.dart';

const String testGroupName = 'groupTest';

final ApiService testApi = ApiService();

Future<void> startTestApp(WidgetTester tester) async {
  await tester.runAsync(() => AuthService().clear());
  testApi.clearToken();
  addTearDown(() async {
    await AuthService().clear();
    testApi.clearToken();
  });
  await tester.pumpWidget(const MyApp());
  await waitFor(tester, find.text('Login'), 'page Login');
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder,
  String description, {
  int maxPolls = 200,
}) async {
  for (var attempt = 0; attempt < maxPolls; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  }
  expect(
    finder,
    findsOneWidget,
    reason: 'Délai dépassé en attendant $description.',
  );
}

Future<T> runApi<T>(WidgetTester tester, Future<T> Function() action) async {
  final result = await tester.runAsync<T>(action);
  if (result == null) throw StateError('Un appel API a retourné null.');
  return result;
}

Future<void> dismissKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> login(
  WidgetTester tester, {
  required String pseudo,
  required String password,
}) async {
  await waitFor(tester, find.text('Se connecter'), 'bouton de connexion');
  final fields = find.byType(TextField);
  expect(fields, findsNWidgets(2));
  await tester.enterText(fields.at(0), pseudo);
  await tester.enterText(fields.at(1), password);
  await dismissKeyboard(tester);
  await tester.tap(find.text('Se connecter'));
  await tester.pump();
  await waitForHome(tester);
  final profile = await fetchMe(tester);
  expect(profile['pseudo']?.toString(), pseudo);
}

Future<void> logout(WidgetTester tester) async {
  await waitForHome(tester);
  await tester.tap(find.byType(PopupMenuButton<String>));
  await waitFor(tester, find.text('Se déconnecter'), 'option de déconnexion');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Se déconnecter'));
  await tester.pump();
  await waitFor(tester, find.text('Login'), 'page Login après déconnexion');
}

Future<void> switchAccount(
  WidgetTester tester, {
  required String pseudo,
  required String password,
}) async {
  await returnHome(tester);
  await logout(tester);
  await login(tester, pseudo: pseudo, password: password);
}

Future<void> waitForHome(WidgetTester tester) => waitFor(
  tester,
  find.textContaining('Coop Loto', findRichText: true),
  'page d’accueil',
);

Future<void> returnHome(WidgetTester tester) async {
  final home = find.textContaining('Coop Loto', findRichText: true);
  for (var attempt = 0; attempt < 8; attempt++) {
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
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
  }
  await waitForHome(tester);
}

Future<void> tapBottomNavigation(WidgetTester tester, String label) async {
  final item = find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );
  await waitFor(tester, item, 'onglet $label');
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> openGroupMenu(
  WidgetTester tester, {
  String groupName = testGroupName,
}) async {
  await returnHome(tester);
  await tapBottomNavigation(tester, 'Groupes');
  await waitFor(tester, find.text('Mes groupes'), 'page Mes groupes');
  final group = find.text(groupName, skipOffstage: false);
  await waitFor(tester, group, 'groupe $groupName');
  await tester.tap(group);
  await tester.pump();
  await waitFor(tester, find.text('Demandes en attente'), 'menu du groupe');
}

Future<void> openPublicGroup(
  WidgetTester tester, {
  String groupName = testGroupName,
  required int groupId,
}) async {
  await returnHome(tester);
  await tapBottomNavigation(tester, 'Recherche');
  await waitFor(tester, find.text('Tous les groupes'), 'groupes disponibles');
  final search = find.byType(TextField);
  await waitFor(tester, search, 'champ de recherche');
  expect(search, findsOneWidget);
  await tester.enterText(search, groupName);
  await dismissKeyboard(tester);
  final result = find.text('Groupe #$groupId');
  final scrollables = find.ancestor(
    of: find.text('Tous les groupes'),
    matching: find.byType(Scrollable),
  );
  expect(scrollables, findsWidgets);
  await tester.scrollUntilVisible(
    result,
    300,
    scrollable: scrollables.last,
    maxScrolls: 30,
  );
  expect(result, findsOneWidget);
  await tester.ensureVisible(result);
  await tester.pumpAndSettle();
  await tester.tap(result);
  await tester.pumpAndSettle();
  await waitFor(
    tester,
    find.text('Présentation du groupe'),
    'fiche publique de $groupName',
  );
  await waitFor(tester, find.text('Groupe #$groupId'), 'identifiant du groupe');
}

Future<void> scrollToText(WidgetTester tester, String text) async {
  final target = find.text(text, skipOffstage: false);
  final scrollables = find.byType(Scrollable);
  expect(scrollables, findsWidgets);
  await tester.scrollUntilVisible(
    target,
    300,
    scrollable: scrollables.last,
    maxScrolls: 40,
  );
  await tester.pumpAndSettle();
}

Future<Map<String, dynamic>> fetchMe(WidgetTester tester) =>
    runApi(tester, () => testApi.fetchMe());

Future<List<dynamic>> fetchGroups(WidgetTester tester) =>
    runApi(tester, () => testApi.fetchGroups());

Future<List<dynamic>> fetchGroupMembers(
  WidgetTester tester,
  int groupId,
) async {
  final members = await runApi(
    tester,
    () => testApi.fetchGroupMembers(groupId),
  );
  return members.map((member) {
    if (member is! Map) return member;
    final normalized = Map<String, dynamic>.from(member);
    normalized['id'] ??= normalized['member_id'];
    normalized['group'] ??= normalized['group_id'];
    normalized['user'] ??= normalized['user_id'];
    return normalized;
  }).toList();
}

Future<List<dynamic>> fetchMyGroups(WidgetTester tester) =>
    runApi(tester, () => testApi.fetchMyGroups());

Future<List<dynamic>> fetchGroupGrids(WidgetTester tester, int groupId) =>
    runApi(tester, () => testApi.fetchGroupGrids(groupId));

Future<List<dynamic>> fetchNextDrawGrids(WidgetTester tester, int groupId) =>
    runApi(tester, () => testApi.fetchGroupGridsNextDraw(groupId));

Future<List<dynamic>> fetchDraws(WidgetTester tester) =>
    runApi(tester, () => testApi.fetchEuromillionsDraws());

Map<String, dynamic> findGroup(List<dynamic> groups, String groupName) {
  for (final item in groups) {
    if (item is Map && item['name']?.toString() == groupName) {
      return Map<String, dynamic>.from(item);
    }
  }
  throw TestFailure('Groupe "$groupName" introuvable.');
}

List<Map<String, dynamic>> rowsForPseudo(List<dynamic> rows, String pseudo) =>
    rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .where((row) => row['pseudo']?.toString() == pseudo)
        .toList();

int toInt(dynamic value) {
  final parsed = value is num ? value.toInt() : int.tryParse('$value');
  if (parsed == null) {
    throw TestFailure('Identifiant numérique invalide : $value.');
  }
  return parsed;
}

String? textValue(dynamic value) => value?.toString();
