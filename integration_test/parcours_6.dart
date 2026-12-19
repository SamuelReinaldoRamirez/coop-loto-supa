import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:coop_loto_supa/services/api_service.dart';
import 'package:coop_loto_supa/utils/euromillions_utils.dart';
import 'package:coop_loto_supa/widgets/euromillions/draw_card.dart';
import 'package:coop_loto_supa/widgets/simulation/simulation_number_grid.dart';
import 'parcours_test_support.dart';

const String _globalAdmin = 'adminGlobalTest';
const String _member = 'membreTest';
const String _globalAdminPassword = String.fromEnvironment(
  'TEST_ADMIN_GLOBAL_PASSWORD',
);
const String _memberPassword = String.fromEnvironment('TEST_MEMBER_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  testWidgets(
    'Parcours 6 - tirages, statistiques et cohérence des historiques',
    (tester) async {
      expect(
        _globalAdminPassword,
        isNotEmpty,
        reason: 'Fournir TEST_ADMIN_GLOBAL_PASSWORD via --dart-define.',
      );
      expect(
        _memberPassword,
        isNotEmpty,
        reason: 'Fournir TEST_MEMBER_PASSWORD via --dart-define.',
      );

      await startTestApp(tester);
      await login(tester, pseudo: _globalAdmin, password: _globalAdminPassword);
      expect((await fetchMe(tester))['isSuperAdmin'], isTrue);

      final initialDraws = await fetchDraws(tester);
      expect(initialDraws, isNotEmpty);
      final initialSnapshot = initialDraws.map(_drawFingerprint).toList();
      _verifyDrawRows(initialDraws);
      final latestDraw = _latestDraw(initialDraws);

      await tapBottomNavigation(tester, 'Jeux');
      await waitFor(tester, find.text('Jeux'), 'page Jeux');
      await tester.tap(find.text('Euromillions'));
      await tester.pump();
      await waitFor(tester, find.text('Euromillions'), 'page Euromillions');
      await waitFor(
        tester,
        find.byTooltip('Collecter les tirages'),
        'action de collecte réservée au super-administrateur',
      );
      await waitFor(tester, find.byType(DrawCard), 'premiers tirages affichés');

      final drawCards = find.byType(Card);
      expect(
        drawCards.evaluate().length,
        greaterThan(0),
        reason: 'Au moins un tirage doit être rendu dans la page.',
      );
      await scrollToText(tester, formatDrawDate(latestDraw['draw_date']));

      await tester.tap(find.byTooltip('Afficher les statistiques'));
      await tester.pumpAndSettle();
      await waitFor(
        tester,
        find.byTooltip('Masquer les statistiques'),
        'mode statistiques',
      );
      expect(find.text('Euromillions'), findsOneWidget);

      await tester.tap(find.byTooltip('Collecter les tirages'));
      await tester.pump();
      await waitFor(
        tester,
        find.text('Collecte Euromillions'),
        'page de collecte',
      );
      await waitFor(tester, find.text('Période'), 'sélecteur de période');
      await tester.tap(find.text('Sélectionner une période'));
      await tester.pumpAndSettle();
      expect(find.byType(TableCalendar), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      final drawsAfterRead = await fetchDraws(tester);
      expect(
        drawsAfterRead.map(_drawFingerprint).toSet(),
        initialSnapshot.toSet(),
        reason:
            'Ouvrir les pages et les statistiques ne doit pas modifier '
            'les tirages.',
      );

      await switchAccount(tester, pseudo: _member, password: _memberPassword);
      final groups = await fetchGroups(tester);
      final group = findGroup(groups, testGroupName);
      final groupId = toInt(group['id'] ?? group['group_id']);

      await tapBottomNavigation(tester, 'Jeux');
      await waitFor(tester, find.text('Jeux'), 'page Jeux pour membreTest');
      await tester.tap(find.text('Euromillions'));
      await tester.pump();
      await waitFor(tester, find.text('Euromillions'), 'Euromillions membre');
      await waitFor(
        tester,
        find.byType(DrawCard),
        'premiers tirages du membre affichés',
      );
      expect(find.byTooltip('Collecter les tirages'), findsNothing);
      final memberStats = await runApi(
        tester,
        () => ApiService().fetchCurrentEuromillionsStats(),
      );
      expect(memberStats, isNotEmpty);
      await tester.tap(find.byTooltip('Afficher les statistiques'));
      await tester.pumpAndSettle();
      await waitFor(
        tester,
        find.byTooltip('Masquer les statistiques'),
        'statistiques EuroMillions du membre',
      );

      await scrollToText(tester, formatDrawDate(latestDraw['draw_date']));
      await waitFor(
        tester,
        find.text(formatDrawDate(latestDraw['draw_date'])),
        'date du tirage le plus récent dans les statistiques',
      );

      await returnHome(tester);
      await openGroupMenu(tester);
      final rules = find.text('Règles du groupe');
      await tester.ensureVisible(rules);
      await tester.tap(rules);
      await tester.pumpAndSettle();
      await waitFor(
        tester,
        find.text('Modification des règles'),
        'contenu des règles du groupe',
      );

      await tester.tap(find.text('Options du groupe'));
      await tester.pumpAndSettle();
      final historyOption = find.text('Historique des tirages');
      await tester.ensureVisible(historyOption);
      await tester.tap(historyOption);
      await tester.pump();
      await waitFor(
        tester,
        find.text('Historique du groupe'),
        'historique de groupTest',
      );
      await waitFor(
        tester,
        find.byType(DrawCard),
        'tirages de l’historique affichés',
      );
      await scrollToText(tester, formatDrawDate(latestDraw['draw_date']));

      final groupDraws = await fetchDraws(tester);
      final fingerprints = groupDraws.map(_drawFingerprint).toSet();
      expect(
        initialSnapshot.every(fingerprints.contains),
        isTrue,
        reason: 'L’historique de groupe doit utiliser les tirages réels.',
      );

      await returnHome(tester);
      await openGroupMenu(tester);
      await tester.tap(find.text('Nouvelle grille'));
      await tester.pump();
      await waitFor(tester, find.text('Simuler une grille'), 'simulation');
      await waitFor(
        tester,
        find.byType(SimulationNumberGrid),
        'simulation prête avant la navigation',
      );
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pump();
      await waitFor(
        tester,
        find.text('Tirages précédents'),
        'page Tirages précédents',
      );
      await waitFor(
        tester,
        find.text('${initialDraws.length} tirages disponibles'),
        'nombre de tirages disponibles',
      );
      await tester.tap(find.byTooltip('Actualiser les tirages'));
      await tester.pumpAndSettle();
      expect(find.text('Aucun tirage disponible.'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await waitFor(
        tester,
        find.byType(SimulationNumberGrid),
        'simulation restaurée après les tirages précédents',
      );
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump();
      await waitFor(
        tester,
        find.text('Grilles jouées par votre groupe'),
        'grilles du groupe',
      );
      await waitFor(
        tester,
        find.textContaining('Historique :'),
        'calculs du groupe sur l’historique courant',
      );
      expect(await fetchGroupGrids(tester, groupId), isA<List<dynamic>>());

      debugPrint(
        '\x1B[31m[PARCOURS 6] ÉTAPES DESTRUCTRICES NON EXÉCUTÉES : '
        'les scénarios avec suppression de tirages, trous d’historique, '
        'collecte réelle et restauration nécessitent le DDL des tables '
        'et un instantané SQL. Ne supprimez aucun tirage avant cette '
        'préparation.\x1B[0m',
      );
      await returnHome(tester);
      await logout(tester);
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

void _verifyDrawRows(List<dynamic> draws) {
  final ids = <int>{};
  for (final draw in draws) {
    if (draw is! Map) {
      throw TestFailure('Chaque tirage doit être un objet JSON.');
    }
    final row = Map<String, dynamic>.from(draw);
    final id = toInt(row['id']);
    expect(ids.add(id), isTrue, reason: 'Tirage dupliqué : id=$id.');
    final date = DateTime.tryParse(row['draw_date']?.toString() ?? '');
    expect(date, isNotNull, reason: 'Date invalide pour le tirage $id.');
    for (final key in ['n1', 'n2', 'n3', 'n4', 'n5', 'e1', 'e2']) {
      expect(
        int.tryParse(row[key]?.toString() ?? ''),
        isNotNull,
        reason: 'Valeur $key absente/invalide pour le tirage $id.',
      );
    }
  }
}

String _drawFingerprint(dynamic draw) {
  if (draw is! Map) throw TestFailure('Format de tirage invalide.');
  final row = Map<String, dynamic>.from(draw);
  return [
    row['id'],
    row['draw_date'],
    row['n1'],
    row['n2'],
    row['n3'],
    row['n4'],
    row['n5'],
    row['e1'],
    row['e2'],
  ].join('|');
}

Map<String, dynamic> _latestDraw(List<dynamic> draws) => draws
    .map((draw) => Map<String, dynamic>.from(draw as Map))
    .reduce(
      (a, b) =>
          DateTime.parse(
            a['draw_date'].toString(),
          ).isAfter(DateTime.parse(b['draw_date'].toString()))
          ? a
          : b,
    );
