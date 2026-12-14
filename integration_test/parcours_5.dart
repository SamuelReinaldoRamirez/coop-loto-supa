import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'package:coop_loto_supa/widgets/simulation/simulation_number_grid.dart';
import 'parcours_test_support.dart';

const String _member = 'membreTest';
const String _memberPassword = String.fromEnvironment('TEST_MEMBER_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tzdata.initializeTimeZones();
  });

  testWidgets('Parcours 5 - création, validation et affichage des grilles', (
    tester,
  ) async {
    expect(
      _memberPassword,
      isNotEmpty,
      reason: 'Fournir TEST_MEMBER_PASSWORD via --dart-define.',
    );
    await startTestApp(tester);
    await login(tester, pseudo: _member, password: _memberPassword);

    final groups = await fetchGroups(tester);
    final group = findGroup(groups, testGroupName);
    final groupId = toInt(group['id'] ?? group['group_id']);
    final me = await fetchMe(tester);
    final memberRows = rowsForPseudo(
      await fetchGroupMembers(tester, groupId),
      _member,
    ).where((row) => toInt(row['group']) == groupId).toList();
    expect(memberRows, hasLength(1));
    expect(memberRows.single['request_status'], 'accepted');
    expect(memberRows.single['adminStatus'], isNot('accepted'));
    final memberId = toInt(me['id']);
    final creditsBefore = _creditBalance(me);

    final gridsBefore = await fetchNextDrawGrids(tester, groupId);
    final existingIds = _gridIds(gridsBefore);
    await openGroupMenu(tester);
    await tester.tap(find.text('Nouvelle grille'));
    await tester.pump();
    await waitFor(tester, find.text('Simuler une grille'), 'simulation');

    await _selectNumber(tester, 1);
    await _tapGenerate(tester);
    await waitFor(
      tester,
      find.text('Sélectionne exactement 5 numéros et 2 étoiles.'),
      'validation de grille incomplète',
    );
    expect(
      _gridIds(await fetchNextDrawGrids(tester, groupId)),
      existingIds,
      reason: 'Une grille incomplète ne doit pas être enregistrée.',
    );

    for (final number in [2, 3, 4, 5]) {
      await _selectNumber(tester, number);
    }
    await _selectStar(tester, 1);
    await _tapGenerate(tester);
    await waitFor(
      tester,
      find.text('Sélectionne exactement 5 numéros et 2 étoiles.'),
      'validation avec étoiles manquantes',
    );
    expect(
      _gridIds(await fetchNextDrawGrids(tester, groupId)),
      existingIds,
      reason: 'Une grille avec moins de deux étoiles ne doit pas être créée.',
    );

    await _selectStar(tester, 2);
    await _tapGenerate(tester);
    await waitFor(
      tester,
      find.textContaining('Grille ajoutée au groupe pour le'),
      'enregistrement de la grille valide',
    );

    final firstSave = await fetchNextDrawGrids(tester, groupId);
    final created = firstSave
        .where((grid) => !existingIds.contains(_gridId(grid)))
        .toList();
    expect(created, hasLength(1));
    final createdGrid = _asMap(created.single);
    expect(_gridId(createdGrid), greaterThan(0));
    debugPrint(
      '\x1B[31m[PARCOURS 5] Grille créée : id=${_gridId(createdGrid)}. '
      'La supprimer/restaurer après le test avec le schéma réel des grilles.\x1B[0m',
    );
    _expectGridValues(createdGrid, [1, 2, 3, 4, 5], [1, 2]);
    _expectGridOwner(createdGrid, memberId, _member);

    debugPrint(
      '\x1B[31m[PARCOURS 5] À NETTOYER APRÈS LE TEST : '
      'supprimer uniquement la grille id=${_gridId(createdGrid)} '
      'après vérification du nom réel de la table backend.\x1B[0m',
    );

    final idsBeforeDuplicate = _gridIds(firstSave);
    final duplicateResult = await _tryCreateDuplicate(tester);
    final afterDuplicate = await fetchNextDrawGrids(tester, groupId);
    final duplicateRows = afterDuplicate
        .where((grid) => _matchesGrid(grid, [1, 2, 3, 4, 5], [1, 2]))
        .toList();
    final duplicateIds = duplicateRows.map(_gridId).toSet();
    expect(
      duplicateIds.difference(idsBeforeDuplicate).length,
      lessThanOrEqualTo(1),
      reason: 'Un seul deuxième enregistrement peut résulter de la tentative.',
    );
    if (duplicateIds.difference(idsBeforeDuplicate).isNotEmpty) {
      debugPrint('[PARCOURS 5] Les grilles identiques sont autorisées.');
    } else {
      debugPrint(
        '[PARCOURS 5] La deuxième grille identique a été refusée '
        'ou fusionnée : $duplicateResult',
      );
    }
    for (final grid in duplicateRows) {
      _expectGridOwner(grid, memberId, _member);
    }
    debugPrint(
      '\x1B[31m[PARCOURS 5] IDs de grilles à restaurer/supprimer : '
      '${duplicateIds.where((id) => !existingIds.contains(id)).toList()} '
      '— SQL exact en attente du schéma backend.\x1B[0m',
    );

    final creditsAfter = _creditBalance(await fetchMe(tester));
    expect(creditsAfter, greaterThanOrEqualTo(0));
    debugPrint(
      '[PARCOURS 5] Crédits membreTest : $creditsBefore -> $creditsAfter '
      '(tarif non présumé).',
    );

    await returnHome(tester);
    await tapBottomNavigation(tester, 'Groupes');
    await waitFor(tester, find.text('Mes groupes'), 'Mes groupes');
    final groupCard = find.text(testGroupName, skipOffstage: false);
    await waitFor(tester, groupCard, 'groupTest');
    await tester.tap(groupCard);
    await tester.pump();
    await waitFor(tester, find.text('Nouvelle grille'), 'menu de groupe');
    await tester.tap(find.text('Nouvelle grille'));
    await tester.pump();
    await waitFor(tester, find.text('Simuler une grille'), 'simulation');
    await tester.tap(find.byTooltip('Afficher les analyses'));
    await tester.pump();
    await tester.tap(find.byTooltip('Afficher les carrés'));
    await tester.pump();
    await _checkSliderBounds(tester);

    await tester.tap(find.byIcon(Icons.arrow_left_rounded));
    await tester.pump();
    await waitFor(
      tester,
      find.text('Grilles jouées par votre groupe'),
      'grilles jouées du groupe',
    );
    final groupGrids = await fetchNextDrawGrids(tester, groupId);
    await waitFor(
      tester,
      find.text('${groupGrids.length} grille(s) enregistrée(s)'),
      'nombre de grilles du groupe',
    );
    await tester.tap(find.byTooltip('Actualiser les grilles'));
    await tester.pumpAndSettle();
    expect(find.text('Erreur lors du chargement'), findsNothing);
    await returnHome(tester);
    await logout(tester);
  }, timeout: const Timeout(Duration(minutes: 8)));
}

Future<void> _selectNumber(WidgetTester tester, int number) async {
  final finder = find.descendant(
    of: find.byType(SimulationNumberGrid),
    matching: find.text('$number'),
  );
  await waitFor(tester, finder, 'numéro $number');
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pump();
}

Future<void> _selectStar(WidgetTester tester, int star) async {
  final finder = find.text('★$star');
  await waitFor(tester, finder, 'étoile $star');
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _tapGenerate(WidgetTester tester) async {
  final button = find.text('Générer cette grille');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

Future<dynamic> _tryCreateDuplicate(WidgetTester tester) async {
  for (final number in [1, 2, 3, 4, 5]) {
    await _selectNumber(tester, number);
  }
  for (final star in [1, 2]) {
    await _selectStar(tester, star);
  }
  await _tapGenerate(tester);
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
  return find.byType(SnackBar).evaluate().isEmpty
      ? 'aucun message d’erreur'
      : tester.widget<SnackBar>(find.byType(SnackBar)).content;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is! Map) {
    throw TestFailure('Une grille doit être renvoyée comme objet JSON.');
  }
  return Map<String, dynamic>.from(value);
}

int _gridId(dynamic grid) {
  final row = _asMap(grid);
  return toInt(row['id'] ?? row['grid_id']);
}

Set<int> _gridIds(List<dynamic> grids) => grids.map(_gridId).toSet();

void _expectGridValues(
  Map<String, dynamic> grid,
  List<int> numbers,
  List<int> stars,
) {
  expect(_readNumbers(grid), numbers);
  expect(_readStars(grid), stars);
}

List<int> _readNumbers(Map<String, dynamic> grid) {
  final value = grid['numbers'];
  final numbers = value is List
      ? value.map(toInt).toList()
      : [for (var index = 1; index <= 5; index++) toInt(grid['n$index'])];
  return numbers..sort();
}

List<int> _readStars(Map<String, dynamic> grid) {
  final value = grid['stars'];
  final stars = value is List
      ? value.map(toInt).toList()
      : [toInt(grid['e1']), toInt(grid['e2'])];
  return stars..sort();
}

bool _matchesGrid(dynamic grid, List<int> numbers, List<int> stars) {
  final row = _asMap(grid);
  try {
    return listEquals(_readNumbers(row), numbers) &&
        listEquals(_readStars(row), stars);
  } on TestFailure {
    return false;
  }
}

void _expectGridOwner(Map<String, dynamic> grid, int userId, String pseudo) {
  final owner = grid['user'] ?? grid['user_id'] ?? grid['owner_id'];
  final authorPseudo =
      grid['author_pseudo'] ?? grid['pseudo'] ?? grid['username'];
  if (owner == null && authorPseudo == null) {
    throw TestFailure(
      'Champ auteur de grille absent. Clés disponibles : ${grid.keys.toList()}',
    );
  }
  if (owner != null) expect(toInt(owner), userId);
  if (authorPseudo != null) expect(authorPseudo.toString(), pseudo);
}

int _creditBalance(Map<String, dynamic> profile) {
  final value = profile['credits'];
  if (value is num) return value.toInt();
  final parsed = int.tryParse(value?.toString() ?? '');
  if (parsed == null) throw TestFailure('Solde credits absent de /me.');
  return parsed;
}

Future<void> _checkSliderBounds(WidgetTester tester) async {
  final initialSliders = find.byType(Slider);
  expect(initialSliders, findsWidgets);
  final sliderCount = initialSliders.evaluate().length;

  for (var index = 0; index < sliderCount; index++) {
    final sliderFinder = find.byType(Slider).at(index);
    await tester.ensureVisible(sliderFinder);
    var slider = tester.widget<Slider>(sliderFinder);
    expect(slider.value, inInclusiveRange(slider.min, slider.max));

    await tester.drag(sliderFinder, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    slider = tester.widget<Slider>(sliderFinder);
    expect(
      slider.value,
      closeTo(slider.min, 0.02),
      reason: 'Le curseur $index doit respecter sa borne minimale.',
    );

    await tester.drag(sliderFinder, const Offset(1000, 0));
    await tester.pumpAndSettle();
    slider = tester.widget<Slider>(sliderFinder);
    expect(
      slider.value,
      closeTo(slider.max, 0.02),
      reason: 'Le curseur $index doit respecter sa borne maximale.',
    );
  }
}
