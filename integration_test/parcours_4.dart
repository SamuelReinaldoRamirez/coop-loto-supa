import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'parcours_test_support.dart';

const String _globalAdmin = 'adminGlobalTest';
const String _groupAdmin = 'adminGroupeTest';
const String _member = 'membreTest';
const String _user = 'userTest';

const String _globalAdminPassword = String.fromEnvironment(
  'TEST_ADMIN_GLOBAL_PASSWORD',
);
const String _groupAdminPassword = String.fromEnvironment(
  'TEST_ADMIN_GROUPE_PASSWORD',
);
const String _memberPassword = String.fromEnvironment('TEST_MEMBER_PASSWORD');
const String _userPassword = String.fromEnvironment('TEST_USER_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Parcours 4 - rôles, demandes admin, promotion et départ du groupe',
    (tester) async {
      for (final password in [
        _globalAdminPassword,
        _groupAdminPassword,
        _memberPassword,
        _userPassword,
      ]) {
        expect(
          password,
          isNotEmpty,
          reason: 'Tous les mots de passe du parcours 4 sont requis.',
        );
      }

      await startTestApp(tester);
      await login(tester, pseudo: _globalAdmin, password: _globalAdminPassword);
      final globalProfile = await fetchMe(tester);
      expect(globalProfile['isSuperAdmin'], isTrue);
      await _expectGlobalAdminNameOrange(tester);
      await _openAndCheckGroup(tester, expectedAdminPseudo: _groupAdmin);
      expect(find.text('Promouvoir admin'), findsWidgets);
      final groupId = await _groupId(tester);
      final globalMembership = _membership(
        await fetchGroupMembers(tester, groupId),
        _globalAdmin,
        groupId,
      );
      expect(globalMembership['request_status'], 'accepted');
      expect(globalMembership['adminStatus'], 'accepted');

      await switchAccount(
        tester,
        pseudo: _groupAdmin,
        password: _groupAdminPassword,
      );
      final groupAdminProfile = await fetchMe(tester);
      expect(groupAdminProfile['isSuperAdmin'], isNot(true));
      await _expectUsernameNotOrange(tester, _groupAdmin);
      await _openAndCheckGroup(tester, expectedAdminPseudo: _groupAdmin);
      expect(find.text('Promouvoir admin'), findsWidgets);

      await switchAccount(tester, pseudo: _member, password: _memberPassword);
      final memberProfile = await fetchMe(tester);
      expect(memberProfile['isSuperAdmin'], isNot(true));
      final initialMember = _membership(
        await fetchGroupMembers(tester, groupId),
        _member,
        groupId,
      );
      expect(initialMember['request_status'], 'accepted');
      expect(initialMember['adminStatus'], isNot('accepted'));
      await openGroupMenu(tester);
      await waitFor(
        tester,
        find.text('Demander à devenir admin', skipOffstage: false),
        'action de demande d’administration chargée',
      );
      await waitFor(tester, find.text(_member), 'carte de membreTest');
      await scrollToText(tester, 'Demander à devenir admin');
      expect(find.text('Promouvoir admin'), findsNothing);
      expect(find.text('Accepter'), findsNothing);
      expect(find.text('Refuser'), findsNothing);
      expect(find.text('Demander à devenir admin'), findsOneWidget);

      await _expectPromotionDeniedForMember(tester, groupId: groupId);

      await tester.tap(find.text('Demander à devenir admin'));
      await waitFor(
        tester,
        find.text('Votre demande d’administration est en attente.'),
        'demande de promotion',
      );
      var memberRows = await fetchGroupMembers(tester, groupId);
      var membership = _membership(memberRows, _member, groupId);
      expect(membership['adminStatus']?.toString().toLowerCase(), 'pending');

      await switchAccount(
        tester,
        pseudo: _groupAdmin,
        password: _groupAdminPassword,
      );
      await openGroupMenu(tester);
      await waitFor(
        tester,
        find.text('Demande d’administration', skipOffstage: false),
        'demande d’administration chargée',
      );
      await scrollToText(tester, 'Demande d’administration');
      expect(find.text(_member), findsWidgets);
      expect(find.text('Accepter'), findsOneWidget);
      expect(find.text('Refuser'), findsOneWidget);
      await tester.tap(find.text('Refuser'));
      memberRows = await _waitForAdminRequestDecision(
        tester,
        groupId: groupId,
        pseudo: _member,
      );

      membership = _membership(memberRows, _member, groupId);
      expect(
        membership['adminStatus']?.toString().toLowerCase(),
        isNot('pending'),
        reason: 'Le refus doit mettre fin à la demande de promotion.',
      );
      expect(
        membership['adminStatus']?.toString().toLowerCase(),
        isNot('accepted'),
        reason: 'Une demande refusée ne doit pas promouvoir membreTest.',
      );

      await switchAccount(tester, pseudo: _user, password: _userPassword);
      final userMembership = _membership(
        await fetchGroupMembers(tester, groupId),
        _user,
        groupId,
      );
      expect(userMembership['request_status'], 'accepted');
      expect(
        userMembership['adminStatus'],
        isNot('accepted'),
        reason: 'userTest doit rester membre simple avant son départ.',
      );
      await _leaveGroup(tester, groupId: groupId, pseudo: _user);

      await switchAccount(
        tester,
        pseudo: _groupAdmin,
        password: _groupAdminPassword,
      );
      await _promoteMemberFromGroupAdmin(
        tester,
        groupId: groupId,
        targetPseudo: _member,
      );

      await switchAccount(tester, pseudo: _member, password: _memberPassword);
      await _leaveGroup(tester, groupId: groupId, pseudo: _member);
      await returnHome(tester);
      await logout(tester);

      debugPrint(
        '\x1B[31m[PARCOURS 4] RESTAURATION SQL REQUISE : '
        'restaurer les lignes Members sauvegardées avant le test.\x1B[0m',
      );
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

Future<void> _openAndCheckGroup(
  WidgetTester tester, {
  required String expectedAdminPseudo,
}) async {
  await openGroupMenu(tester);
  await waitFor(
    tester,
    find.text('Membres du groupe'),
    'liste des membres du groupe',
  );
  await waitFor(
    tester,
    find.text(expectedAdminPseudo),
    'compte administrateur attendu',
  );
  final groups = await fetchGroups(tester);
  final groupId = toInt(findGroup(groups, testGroupName)['id']);
  final members = await fetchGroupMembers(tester, groupId);
  final membership = _membership(members, expectedAdminPseudo, groupId);
  expect(membership['request_status'], 'accepted');
  expect(membership['adminStatus'], 'accepted');
}

Future<void> _expectGlobalAdminNameOrange(WidgetTester tester) async {
  await _waitForHomeProfileLoaded(tester);
  final richText = find.byWidgetPredicate(
    (widget) =>
        widget is RichText && widget.text.toPlainText().contains(_globalAdmin),
  );
  expect(richText, findsOneWidget);
  final span = tester.widget<RichText>(richText).text as TextSpan;
  final adminSpan = span.children!.cast<TextSpan>().firstWhere(
    (child) => child.text == _globalAdmin,
  );
  expect(adminSpan.style?.color, Colors.orange);
  expect(adminSpan.style?.fontWeight, FontWeight.bold);
}

Future<void> _expectUsernameNotOrange(
  WidgetTester tester,
  String pseudo,
) async {
  await _waitForHomeProfileLoaded(tester);
  final richText = find.byWidgetPredicate(
    (widget) =>
        widget is RichText && widget.text.toPlainText().contains(pseudo),
  );
  expect(richText, findsOneWidget);
  final span = tester.widget<RichText>(richText).text as TextSpan;
  final userSpan = span.children!.cast<TextSpan>().firstWhere(
    (child) => child.text == pseudo,
  );
  expect(userSpan.style?.color, isNot(Colors.orange));
  expect(userSpan.style?.fontWeight, isNot(FontWeight.bold));
}

Future<void> _waitForHomeProfileLoaded(WidgetTester tester) async {
  final loadingIndicator = find.descendant(
    of: find.byType(AppBar),
    matching: find.byType(CircularProgressIndicator),
  );

  for (var attempt = 0; attempt < 200; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (loadingIndicator.evaluate().isEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  }

  expect(
    loadingIndicator,
    findsNothing,
    reason: 'Le profil Home doit finir de charger avant de vérifier son style.',
  );
}

Future<int> _groupId(WidgetTester tester) async {
  final group = findGroup(await fetchGroups(tester), testGroupName);
  return toInt(group['id'] ?? group['group_id']);
}

Map<String, dynamic>? _membershipOrNull(
  List<dynamic> members,
  String pseudo,
  int groupId,
) {
  final matches = rowsForPseudo(
    members,
    pseudo,
  ).where((row) => toInt(row['group']) == groupId).toList();
  expect(matches.length, lessThanOrEqualTo(1));
  return matches.isEmpty ? null : matches.single;
}

Map<String, dynamic> _membership(
  List<dynamic> members,
  String pseudo,
  int groupId,
) {
  final membership = _membershipOrNull(members, pseudo, groupId);
  expect(membership, isNotNull);
  return membership!;
}

Future<List<dynamic>> _waitForAdminRequestDecision(
  WidgetTester tester, {
  required int groupId,
  required String pseudo,
}) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    final members = await fetchGroupMembers(tester, groupId);
    final membership = _membership(members, pseudo, groupId);
    final status = membership['adminStatus']?.toString().toLowerCase();
    if (status != 'pending') return members;

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
  }

  throw TestFailure(
    'La demande d’administration de $pseudo est toujours pending '
    'après 6 secondes.',
  );
}

Future<List<dynamic>> _waitForAdminPromotion(
  WidgetTester tester, {
  required int groupId,
  required String pseudo,
}) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    final members = await fetchGroupMembers(tester, groupId);
    final membership = _membership(members, pseudo, groupId);
    if (membership['adminStatus']?.toString().toLowerCase() == 'accepted') {
      return members;
    }

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
  }

  throw TestFailure(
    'La promotion de $pseudo n’est toujours pas confirmée après 6 secondes.',
  );
}

Future<void> _expectPromotionDeniedForMember(
  WidgetTester tester, {
  required int groupId,
}) async {
  final rows = await fetchGroupMembers(tester, groupId);
  final admin = _membership(rows, _groupAdmin, groupId);
  final memberId = toInt(admin['member_id'] ?? admin['id']);
  String? denialMessage;
  final promotionSucceeded = await tester.runAsync<bool>(() async {
    try {
      await testApi.promoteGroupMember(groupId: groupId, memberId: memberId);
      return true;
    } on Exception catch (error) {
      denialMessage = error.toString();
      debugPrint('[PARCOURS 4] Promotion non autorisée : $error');
      return false;
    }
  });

  expect(
    promotionSucceeded,
    isFalse,
    reason: 'Le backend doit refuser la promotion demandée par un membre.',
  );
  expect(
    denialMessage,
    contains(
      'Action réservée aux administrateurs du groupe et aux superadministrateurs.',
    ),
    reason: 'Le backend doit refuser cette promotion pour manque de droits.',
  );

  final after = await fetchGroupMembers(tester, groupId);
  expect(_membership(after, _groupAdmin, groupId)['adminStatus'], 'accepted');
}

Future<void> _promoteMemberFromGroupAdmin(
  WidgetTester tester, {
  required int groupId,
  required String targetPseudo,
}) async {
  final before = await fetchGroupMembers(tester, groupId);
  final target = _membership(before, targetPseudo, groupId);
  expect(target['request_status'], 'accepted');
  expect(target['adminStatus'], isNot('accepted'));

  await openGroupMenu(tester);
  await waitFor(
    tester,
    find.text(targetPseudo, skipOffstage: false),
    'carte de $targetPseudo chargée',
  );
  await scrollToText(tester, targetPseudo);

  final card = find.ancestor(
    of: find.text(targetPseudo),
    matching: find.byType(Card),
  );
  final promote = find.descendant(
    of: card.first,
    matching: find.text('Promouvoir admin'),
  );
  await waitFor(tester, promote, 'action de promotion pour $targetPseudo');
  await tester.ensureVisible(promote.first);
  await tester.pumpAndSettle();
  await tester.tap(promote);
  await waitFor(tester, find.text('Promouvoir'), 'confirmation de promotion');
  await tester.tap(find.text('Promouvoir'));

  final after = await _waitForAdminPromotion(
    tester,
    groupId: groupId,
    pseudo: targetPseudo,
  );
  expect(_membership(after, targetPseudo, groupId)['adminStatus'], 'accepted');
}

Future<void> _leaveGroup(
  WidgetTester tester, {
  required int groupId,
  required String pseudo,
}) async {
  await returnHome(tester);
  await tapBottomNavigation(tester, 'Groupes');
  await waitFor(tester, find.text('Mes groupes'), 'Mes groupes');
  final group = find.text(testGroupName, skipOffstage: false);
  await waitFor(tester, group, '$testGroupName dans Mes groupes');
  final card = find.ancestor(of: group, matching: find.byType(Card)).first;
  final leave = find.descendant(
    of: card,
    matching: find.byTooltip('Quitter le groupe'),
  );
  await tester.tap(leave);
  await waitFor(
    tester,
    find.text('Quitter le groupe'),
    'confirmation de départ',
  );
  await tester.tap(find.text('Quitter le groupe').last);
  await waitFor(
    tester,
    find.text('Vous avez quitté "$testGroupName".'),
    'confirmation du départ',
  );
  final remaining = await fetchMyGroups(tester);
  expect(
    remaining.where(
      (item) =>
          item is Map &&
          (item['id']?.toString() == groupId.toString() ||
              item['name']?.toString() == testGroupName),
    ),
    isEmpty,
    reason: '$pseudo ne doit plus voir groupTest dans Mes groupes.',
  );
  final rows = await fetchGroupMembers(tester, groupId);
  expect(
    rowsForPseudo(rows, pseudo).where((row) => toInt(row['group']) == groupId),
    isEmpty,
    reason: 'L’adhésion de $pseudo doit être supprimée du backend.',
  );
}
