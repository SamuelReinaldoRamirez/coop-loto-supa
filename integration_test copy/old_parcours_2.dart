
// import 'dart:async';

// import 'package:flutter/material.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:integration_test/integration_test.dart';

// import 'package:coop_loto_supa/main.dart' as app;
// import 'package:coop_loto_supa/services/api_service.dart';

// /// ============================================================================
// /// PARCOURS 2 : DEMANDES D'ADHÉSION ET GESTION DES PERMISSIONS
// /// ============================================================================
// ///
// /// BLOC 1 - CONDITIONS INITIALES
// ///
// /// Voir le script SQL Parcours 2 - Bloc 1.
// ///
// /// Comptes :
// ///
// ///   userTest
// ///     - Utilisateur normal.
// ///     - Aucune ligne Members.
// ///
// ///   adminGlobalExterneTest
// ///     - Superadministrateur global.
// ///     - Non-membre de groupTest.
// ///
// ///   adminGlobalMembreTest
// ///     - Membre accepté de groupTest.
// ///     - Pas administrateur du groupe.
// ///     - Pas superadministrateur global.
// ///
// ///   adminGroupeTest
// ///     - Membre accepté de groupTest.
// ///     - Administrateur du groupe.
// ///
// /// GROUPE :
// ///
// ///   groupTest
// ///     - Existe.
// ///     - Identifiant récupéré dynamiquement.
// ///
// /// MOTS DE PASSE :
// ///
// ///   --dart-define=TEST_USER_PASSWORD=...
// ///   --dart-define=TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD=...
// ///   --dart-define=TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD=...
// ///   --dart-define=TEST_ADMIN_GROUPE_PASSWORD=...
// ///
// /// ============================================================================
// ///
// /// BLOC 2 - DESCRIPTION DU TEST
// ///
// /// ÉTAPE 1 - userTest demande à rejoindre groupTest.
// /// ÉTAPE 2 - Vérification de l'absence de demande en double.
// /// ÉTAPE 3 - Superadministrateur global externe : consultation des demandes
// ///           et vérification des droits d'action.
// /// ÉTAPE 4 - Membre simple : consultation des demandes et vérification
// ///           de l'absence de droits d'action.
// /// ÉTAPE 5 - Administrateur du groupe : acceptation de la demande.
// /// ÉTAPE 6 - userTest : vérification de son adhésion dans Mes groupes.
// ///
// /// Les changements de compte servent uniquement à exécuter les étapes
// /// sous les différentes identités. L'authentification elle-même n'est
// /// pas testée dans ce parcours.
// ///
// /// ============================================================================
// ///
// /// BLOC 3 - SITUATION FINALE
// ///
// /// BASE DE DONNÉES :
// ///
// ///   - userTest est membre accepté de groupTest.
// ///   - La demande n'est plus pending.
// ///
// /// SESSION :
// ///
// ///   - userTest reste connecté à la fin du parcours.
// ///
// /// RESTAURATION :
// ///
// ///   - Exécuter le script SQL Parcours 2 - Bloc 2 pour retrouver
// ///     l'état de sortie du parcours 1.
// ///
// /// ============================================================================

// const String _groupName = 'groupTest';

// const String _userTest = 'userTest';
// const String _adminGlobalExterneTest = 'adminGlobalExterneTest';
// const String _adminGlobalMembreTest = 'adminGlobalMembreTest';
// const String _adminGroupeTest = 'adminGroupeTest';

// const String _userPassword = String.fromEnvironment(
//   'TEST_USER_PASSWORD',
// );

// const String _adminGlobalExternePassword = String.fromEnvironment(
//   'TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD',
// );

// const String _adminGlobalMembrePassword = String.fromEnvironment(
//   'TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD',
// );

// const String _adminGroupePassword = String.fromEnvironment(
//   'TEST_ADMIN_GROUPE_PASSWORD',
// );

// final ApiService _api = ApiService();

// void main() {
//   IntegrationTestWidgetsFlutterBinding.ensureInitialized();

//   testWidgets(
//     'PARCOURS 2 - Demandes d’adhésion et permissions',
//     (WidgetTester tester) async {
//       // ======================================================================
//       // INITIALISATION
//       // ======================================================================

//       debugPrint('');
//       debugPrint('============================================================');
//       debugPrint('                 DÉBUT DU PARCOURS 2');
//       debugPrint('============================================================');

//       _checkPasswords();

//       // En sortie du parcours 1, l'application est sur Login.
//       // On lance simplement l'application pour commencer le scénario.
//       app.main();

//       await _waitFor(
//         tester,
//         find.text('Login'),
//         timeoutSeconds: 30,
//         description: 'Page Login',
//       );

//       // Recherche du groupe par son nom exact.
//       debugPrint('');
//       debugPrint('[PARCOURS 2][INITIALISATION] Recherche de $_groupName.');

//       final groups = await _api.fetchGroups();

//       final group = _findGroupByName(
//         groups,
//         _groupName,
//       );

//       final int groupId = _toInt(
//         group['id'] ?? group['group_id'],
//       );

//       debugPrint(
//         '[PARCOURS 2][INITIALISATION] Groupe trouvé : '
//         '$_groupName (ID : $groupId).',
//       );

//       // Connexion de userTest uniquement pour vérifier l'état initial.
//       await _loginForScenario(
//         tester,
//         _userTest,
//         _userPassword,
//       );

//       final initialMembers = await _api.fetchGroupMembers(groupId);

//       expect(
//         _membersForPseudo(initialMembers, _userTest),
//         isEmpty,
//         reason:
//             'userTest doit être absent de Members avant sa demande.',
//       );

//       debugPrint(
//         '[PARCOURS 2][INITIALISATION] OK : userTest ne possède '
//         'aucune ligne Members pour groupTest.',
//       );

//       // ======================================================================
//       // ÉTAPE 1 - DEMANDE D'ADHÉSION DE USERTEST
//       // ======================================================================

//       debugPrint('');
//       debugPrint('------------------------------------------------------------');
//       debugPrint('[PARCOURS 2][ÉTAPE 1] Demande d’adhésion de userTest.');
//       debugPrint('------------------------------------------------------------');

//       await _openGroupSearch(tester);

//       await _openTargetPublicGroup(
//         tester,
//         _groupName,
//         groupId,
//       );

//       expect(
//         find.text('Demander à rejoindre le groupe'),
//         findsOneWidget,
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 1] Clic sur '
//         '"Demander à rejoindre le groupe".',
//       );

//       await tester.tap(
//         find.text('Demander à rejoindre le groupe'),
//       );

//       await _pause(tester, seconds: 2);

//       // Vérification en base.
//       final membersAfterRequest =
//           await _api.fetchGroupMembers(groupId);

//       final userRowsAfterRequest = _membersForPseudo(
//         membersAfterRequest,
//         _userTest,
//       );

//       expect(
//         userRowsAfterRequest.length,
//         1,
//         reason:
//             'La demande doit créer une seule ligne Members.',
//       );

//       expect(
//         userRowsAfterRequest.single['request_status'],
//         'pending',
//         reason:
//             'La demande doit avoir le statut pending.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 1] OK : une ligne Members existe '
//         'pour userTest avec request_status = pending.',
//       );

//       // ======================================================================
//       // ÉTAPE 2 - PROTECTION CONTRE LES DEMANDES EN DOUBLE
//       // ======================================================================

//       debugPrint('');
//       debugPrint('------------------------------------------------------------');
//       debugPrint('[PARCOURS 2][ÉTAPE 2] Protection contre les doublons.');
//       debugPrint('------------------------------------------------------------');

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 2] Tentative d’une seconde demande '
//         'directement via l’API.',
//       );

//       // Une seconde demande peut être refusée par une exception API,
//       // ou être traitée sans exception. Dans les deux cas, la base
//       // ne doit contenir qu'une seule ligne.
//       try {
//         final duplicateResponse =
//             await _api.requestToJoinGroup(groupId);

//         debugPrint(
//           '[PARCOURS 2][ÉTAPE 2] Réponse de la seconde tentative : '
//           '$duplicateResponse',
//         );
//       } catch (e) {
//         debugPrint(
//           '[PARCOURS 2][ÉTAPE 2] Seconde demande refusée : $e',
//         );
//       }

//       final membersAfterDuplicate =
//           await _api.fetchGroupMembers(groupId);

//       final userRowsAfterDuplicate = _membersForPseudo(
//         membersAfterDuplicate,
//         _userTest,
//       );

//       expect(
//         userRowsAfterDuplicate.length,
//         1,
//         reason:
//             'Une seconde demande ne doit pas créer une deuxième ligne.',
//       );

//       expect(
//         userRowsAfterDuplicate.single['request_status'],
//         'pending',
//         reason:
//             'La seconde tentative ne doit pas modifier le statut pending.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 2] OK : une seule ligne Members '
//         'existe toujours pour userTest.',
//       );

//       // ======================================================================
//       // ÉTAPE 3 - SUPERADMINISTRATEUR GLOBAL NON-MEMBRE
//       // ======================================================================

//       debugPrint('');
//       debugPrint('------------------------------------------------------------');
//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 3] Permissions du superadministrateur global '
//         'externe.',
//       );
//       debugPrint('------------------------------------------------------------');

//       await _switchAccount(
//         tester,
//         _adminGlobalExterneTest,
//         _adminGlobalExternePassword,
//       );

//       final externalMe = await _api.fetchMe();

//       final bool isExternalSuperAdmin = _readBool(
//         externalMe,
//         'isSuperAdmin',
//         'is_super_admin',
//       );

//       expect(
//         isExternalSuperAdmin,
//         isTrue,
//         reason:
//             'adminGlobalExterneTest doit être superadministrateur global.',
//       );

//       final externalMembers =
//           await _api.fetchGroupMembers(groupId);

//       expect(
//         _membersForPseudo(
//           externalMembers,
//           _adminGlobalExterneTest,
//         ),
//         isEmpty,
//         reason:
//             'adminGlobalExterneTest ne doit pas être membre de groupTest.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 3] OK : superadministrateur global '
//         'confirmé et extérieur au groupe.',
//       );

//       await _openGroupSearch(tester);

//       await _openTargetPublicGroup(
//         tester,
//         _groupName,
//         groupId,
//       );

//       // Le superadministrateur global doit pouvoir voir la demande.
//       expect(
//         find.text(_userTest),
//         findsWidgets,
//       );

//       expect(
//         find.text('Demande d’adhésion en attente'),
//         findsOneWidget,
//       );

//       // Le code de PendingJoinRequestsSection autorise les
//       // superadministrateurs globaux, même non-membres.
//       _expectButtonEnabled(
//         tester,
//         'Accepter',
//       );

//       _expectButtonEnabled(
//         tester,
//         'Refuser',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 3] OK : les boutons Accepter et Refuser '
//         'sont activés pour le superadministrateur global.',
//       );

//       // On ne clique sur aucun bouton.
//       // L'acceptation sera effectuée par adminGroupeTest.

//       final afterExternalAdmin =
//           await _api.fetchGroupMembers(groupId);

//       expect(
//         _membersForPseudo(
//           afterExternalAdmin,
//           _userTest,
//         ).single['request_status'],
//         'pending',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 3] OK : la demande est toujours pending.',
//       );

//       // ======================================================================
//       // ÉTAPE 4 - MEMBRE SIMPLE SANS DROITS D'ADMINISTRATION
//       // ======================================================================

//       debugPrint('');
//       debugPrint('------------------------------------------------------------');
//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 4] Permissions du membre simple.',
//       );
//       debugPrint('------------------------------------------------------------');

//       await _switchAccount(
//         tester,
//         _adminGlobalMembreTest,
//         _adminGlobalMembrePassword,
//       );

//       final simpleMemberMe = await _api.fetchMe();

//       expect(
//         _readBool(
//           simpleMemberMe,
//           'isSuperAdmin',
//           'is_super_admin',
//         ),
//         isFalse,
//         reason:
//             'adminGlobalMembreTest ne doit pas être superadministrateur.',
//       );

//       final simpleMemberRows =
//           await _api.fetchGroupMembers(groupId);

//       final simpleMemberships = _membersForPseudo(
//         simpleMemberRows,
//         _adminGlobalMembreTest,
//       );

//       expect(
//         simpleMemberships.length,
//         1,
//       );

//       expect(
//         simpleMemberships.single['request_status'],
//         'accepted',
//       );

//       expect(
//         simpleMemberships.single['adminStatus'],
//         isNot('accepted'),
//         reason:
//             'adminGlobalMembreTest doit être membre simple.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 4] OK : membre accepté sans droits '
//         'd’administration du groupe.',
//       );

//       // Un membre simple retrouve le groupe dans Mes groupes.
//       await _openMyGroups(tester);

//       await _openGroupFromMyGroups(
//         tester,
//         _groupName,
//       );

//       // La demande de userTest doit être visible.
//       expect(
//         find.text(_userTest),
//         findsWidgets,
//       );

//       expect(
//         find.text('Demande d’adhésion en attente'),
//         findsOneWidget,
//       );

//       // Les boutons existent mais doivent être désactivés.
//       _expectButtonDisabled(
//         tester,
//         'Accepter',
//       );

//       _expectButtonDisabled(
//         tester,
//         'Refuser',
//       );

//       expect(
//         find.text(
//           'Seuls les administrateurs du groupe et les superadministrateurs '
//           'peuvent accepter ou refuser les demandes.',
//         ),
//         findsOneWidget,
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 4] OK : les boutons sont désactivés '
//         'et le message de restriction est affiché.',
//       );

//       final afterSimpleMember =
//           await _api.fetchGroupMembers(groupId);

//       expect(
//         _membersForPseudo(
//           afterSimpleMember,
//           _userTest,
//         ).single['request_status'],
//         'pending',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 4] OK : la demande est toujours pending.',
//       );

//       // ======================================================================
//       // ÉTAPE 5 - ACCEPTATION PAR ADMINGROUPETEST
//       // ======================================================================

//       debugPrint('');
//       debugPrint('------------------------------------------------------------');
//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 5] Acceptation par adminGroupeTest.',
//       );
//       debugPrint('------------------------------------------------------------');

//       await _switchAccount(
//         tester,
//         _adminGroupeTest,
//         _adminGroupePassword,
//       );

//       final groupAdminRows =
//           await _api.fetchGroupMembers(groupId);

//       final groupAdminMemberships = _membersForPseudo(
//         groupAdminRows,
//         _adminGroupeTest,
//       );

//       expect(
//         groupAdminMemberships.length,
//         1,
//       );

//       expect(
//         groupAdminMemberships.single['request_status'],
//         'accepted',
//       );

//       expect(
//         groupAdminMemberships.single['adminStatus'],
//         'accepted',
//         reason:
//             'adminGroupeTest doit être administrateur du groupe.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 5] OK : adminGroupeTest est administrateur '
//         'accepté de groupTest.',
//       );

//       await _openMyGroups(tester);

//       await _openGroupFromMyGroups(
//         tester,
//         _groupName,
//       );

//       expect(
//         find.text(_userTest),
//         findsWidgets,
//       );

//       expect(
//         find.text('Demande d’adhésion en attente'),
//         findsOneWidget,
//       );

//       _expectButtonEnabled(
//         tester,
//         'Accepter',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 5] Clic sur Accepter.',
//       );

//       await tester.tap(
//         find.text('Accepter'),
//       );

//       await _pause(tester, seconds: 2);

//       // Vérification en base après acceptation.
//       final membersAfterAcceptance =
//           await _api.fetchGroupMembers(groupId);

//       final acceptedUserRows = _membersForPseudo(
//         membersAfterAcceptance,
//         _userTest,
//       );

//       expect(
//         acceptedUserRows.length,
//         1,
//         reason:
//             'L’acceptation ne doit pas créer de doublon.',
//       );

//       expect(
//         acceptedUserRows.single['request_status'],
//         'accepted',
//         reason:
//             'La demande doit passer de pending à accepted.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 5] OK : request_status = accepted.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 5] OK : une seule ligne Members '
//         'existe pour userTest.',
//       );

//       // ======================================================================
//       // ÉTAPE 6 - RETOUR DE USERTEST ET VÉRIFICATION DE SON ADHÉSION
//       // ======================================================================

//       debugPrint('');
//       debugPrint('------------------------------------------------------------');
//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 6] Vérification de l’adhésion de userTest.',
//       );
//       debugPrint('------------------------------------------------------------');

//       await _switchAccount(
//         tester,
//         _userTest,
//         _userPassword,
//       );

//       // Vérification API de Mes groupes.
//       final myGroups = await _api.fetchMyGroups();

//       final matchingGroups = myGroups.where((group) {
//         return group is Map &&
//             (group['name'] ?? '').toString() == _groupName;
//       }).toList();

//       expect(
//         matchingGroups.length,
//         1,
//         reason:
//             'groupTest doit apparaître une seule fois dans Mes groupes.',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 6] OK : groupTest est présent '
//         'dans GET /my_groups.',
//       );

//       // Vérification de l'interface.
//       await _openMyGroups(tester);

//       await _scrollUntilVisible(
//         tester,
//         find.text(_groupName),
//       );

//       expect(
//         find.text(_groupName),
//         findsWidgets,
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 6] OK : groupTest est visible '
//         'dans Mes groupes.',
//       );

//       // Ouverture du groupe depuis Mes groupes.
//       await _openGroupFromMyGroups(
//         tester,
//         _groupName,
//       );

//       // Vérification de l'état final en base.
//       final finalMembers =
//           await _api.fetchGroupMembers(groupId);

//       final finalUserRows = _membersForPseudo(
//         finalMembers,
//         _userTest,
//       );

//       expect(
//         finalUserRows.length,
//         1,
//       );

//       expect(
//         finalUserRows.single['request_status'],
//         'accepted',
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 6] OK : userTest est membre accepté '
//         'de groupTest.',
//       );

//       // La demande pending ne doit plus être affichée.
//       expect(
//         find.text('Demande d’adhésion en attente'),
//         findsNothing,
//       );

//       debugPrint(
//         '[PARCOURS 2][ÉTAPE 6] OK : aucune demande pending '
//         'n’est affichée pour userTest.',
//       );

//       // ======================================================================
//       // FIN
//       // ======================================================================

//       debugPrint('');
//       debugPrint('============================================================');
//       debugPrint('              PARCOURS 2 TERMINÉ AVEC SUCCÈS');
//       debugPrint('============================================================');
//       debugPrint('');
//     },
//   );
// }

// // ============================================================================
// // VALIDATION DES VARIABLES D'ENVIRONNEMENT
// // ============================================================================

// void _checkPasswords() {
//   final missing = <String>[];

//   if (_userPassword.isEmpty) {
//     missing.add('TEST_USER_PASSWORD');
//   }

//   if (_adminGlobalExternePassword.isEmpty) {
//     missing.add('TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD');
//   }

//   if (_adminGlobalMembrePassword.isEmpty) {
//     missing.add('TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD');
//   }

//   if (_adminGroupePassword.isEmpty) {
//     missing.add('TEST_ADMIN_GROUPE_PASSWORD');
//   }

//   if (missing.isNotEmpty) {
//     throw StateError(
//       'Variables --dart-define manquantes : ${missing.join(', ')}',
//     );
//   }
// }

// // ============================================================================
// // ATTENTES
// // ============================================================================

// Future<void> _pause(
//   WidgetTester tester, {
//   int seconds = 1,
// }) async {
//   await tester.pump(
//     Duration(seconds: seconds),
//   );

//   await tester.pump();
// }

// Future<void> _waitFor(
//   WidgetTester tester,
//   Finder finder, {
//   int timeoutSeconds = 15,
//   String? description,
// }) async {
//   final end = DateTime.now().add(
//     Duration(seconds: timeoutSeconds),
//   );

//   while (DateTime.now().isBefore(end)) {
//     await tester.pump(
//       const Duration(milliseconds: 300),
//     );

//     if (finder.evaluate().isNotEmpty) {
//       return;
//     }
//   }

//   throw TestFailure(
//     'Timeout après ${timeoutSeconds}s : '
//     '${description ?? finder.toString()} introuvable.',
//   );
// }

// // ============================================================================
// // AUTHENTIFICATION - UTILISÉE UNIQUEMENT POUR CHANGER DE COMPTE
// // ============================================================================

// Future<void> _loginForScenario(
//   WidgetTester tester,
//   String pseudo,
//   String password,
// ) async {
//   debugPrint(
//     '[PARCOURS 2][COMPTE] Utilisation du compte $pseudo.',
//   );

//   await _waitFor(
//     tester,
//     find.text('Login'),
//     timeoutSeconds: 20,
//     description: 'Page Login',
//   );

//   final fields = find.byType(TextField);

//   expect(
//     fields,
//     findsNWidgets(2),
//     reason:
//         'La page Login doit contenir le champ pseudo et le champ mot de passe.',
//   );

//   await tester.enterText(
//     fields.at(0),
//     pseudo,
//   );

//   await tester.enterText(
//     fields.at(1),
//     password,
//   );

//   await tester.tap(
//     find.text('Se connecter'),
//   );

//   await _waitFor(
//     tester,
//     find.textContaining(
//       'Coop Loto',
//       findRichText: true,
//     ),
//     timeoutSeconds: 30,
//     description: 'Accueil Coop Loto',
//   );

//   debugPrint(
//     '[PARCOURS 2][COMPTE] Compte $pseudo prêt pour le scénario.',
//   );
// }

// Future<void> _switchAccount(
//   WidgetTester tester,
//   String pseudo,
//   String password,
// ) async {
//   debugPrint('');
//   debugPrint(
//     '[PARCOURS 2][COMPTE] Changement vers $pseudo.',
//   );

//   await _logoutFromHome(tester);

//   await _loginForScenario(
//     tester,
//     pseudo,
//     password,
//   );
// }

// Future<void> _logoutFromHome(
//   WidgetTester tester,
// ) async {
//   // Cette action sert uniquement à passer au compte suivant.
//   // Elle ne fait l'objet d'aucune assertion fonctionnelle dans Parcours 2.

//   final logoutIcon = find.byIcon(Icons.logout);

//   if (logoutIcon.evaluate().isNotEmpty) {
//     await tester.tap(logoutIcon.last);
//   } else {
//     final logoutText = find.text('Déconnexion');

//     if (logoutText.evaluate().isNotEmpty) {
//       await tester.tap(logoutText.last);
//     } else {
//       throw TestFailure(
//         'Impossible de trouver le contrôle de déconnexion '
//         'depuis l’accueil pour changer de compte.',
//       );
//     }
//   }

//   await _waitFor(
//     tester,
//     find.text('Login'),
//     timeoutSeconds: 20,
//     description: 'Retour à Login pour changer de compte',
//   );
// }

// // ============================================================================
// // NAVIGATION
// // ============================================================================

// Future<void> _openGroupSearch(
//   WidgetTester tester,
// ) async {
//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Ouverture de Recherche.',
//   );

//   // Le parcours 1 utilise l'icône search pour ouvrir cette page.
//   final searchIcon = find.byIcon(Icons.search);

//   await _waitFor(
//     tester,
//     searchIcon,
//     timeoutSeconds: 10,
//     description: 'Icône Recherche',
//   );

//   await tester.tap(searchIcon.last);

//   // IMPORTANT :
//   // On doit saisir le nom du groupe dans le champ de recherche.
//   // C'est précisément ce qui manquait dans la version précédente.
//   await _waitFor(
//     tester,
//     find.byType(TextField),
//     timeoutSeconds: 10,
//     description: 'Champ de recherche des groupes',
//   );

//   final searchFields = find.byType(TextField);

//   expect(
//     searchFields,
//     findsOneWidget,
//     reason:
//         'La page Recherche doit présenter un seul champ de recherche.',
//   );

//   await tester.enterText(
//     searchFields,
//     _groupName,
//   );

//   await _pause(tester);

//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Recherche saisie : $_groupName.',
//   );

//   await _waitFor(
//     tester,
//     find.text(_groupName),
//     timeoutSeconds: 15,
//     description: 'Résultat exact $_groupName',
//   );
// }

// Future<void> _openTargetPublicGroup(
//   WidgetTester tester,
//   String groupName,
//   int groupId,
// ) async {
//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Ouverture de $groupName.',
//   );

//   final groupFinder = find.text(groupName);

//   await _waitFor(
//     tester,
//     groupFinder,
//     timeoutSeconds: 15,
//     description: 'Carte du groupe $groupName',
//   );

//   await tester.tap(groupFinder.last);

//   await _waitFor(
//     tester,
//     find.text('Présentation du groupe'),
//     timeoutSeconds: 15,
//     description: 'Présentation du groupe',
//   );

//   await _waitFor(
//     tester,
//     find.text('Ton statut'),
//     timeoutSeconds: 10,
//     description: 'Section Ton statut',
//   );

//   expect(
//     find.text('Groupe #$groupId'),
//     findsOneWidget,
//   );

//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Présentation de $groupName ouverte.',
//   );
// }

// Future<void> _openMyGroups(
//   WidgetTester tester,
// ) async {
//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Ouverture de Mes groupes.',
//   );

//   final groupsTab = find.text('Groupes');

//   await _waitFor(
//     tester,
//     groupsTab,
//     timeoutSeconds: 10,
//     description: 'Navigation Groupes',
//   );

//   await tester.tap(groupsTab.last);

//   await _waitFor(
//     tester,
//     find.text('Mes groupes'),
//     timeoutSeconds: 15,
//     description: 'Page Mes groupes',
//   );
// }

// Future<void> _openGroupFromMyGroups(
//   WidgetTester tester,
//   String groupName,
// ) async {
//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Recherche de $groupName dans Mes groupes.',
//   );

//   final groupFinder = find.text(groupName);

//   await _scrollUntilVisible(
//     tester,
//     groupFinder,
//   );

//   await tester.tap(groupFinder.last);

//   await _waitFor(
//     tester,
//     find.text('Membres du groupe'),
//     timeoutSeconds: 15,
//     description: 'Section Membres du groupe',
//   );

//   await _waitFor(
//     tester,
//     find.text('Demandes en attente'),
//     timeoutSeconds: 10,
//     description: 'Section Demandes en attente',
//   );

//   debugPrint(
//     '[PARCOURS 2][NAVIGATION] Menu de $groupName ouvert.',
//   );
// }

// Future<void> _scrollUntilVisible(
//   WidgetTester tester,
//   Finder finder, {
//   int maxScrolls = 12,
// }) async {
//   for (int i = 0; i < maxScrolls; i++) {
//     if (finder.evaluate().isNotEmpty) {
//       return;
//     }

//     final scrollables = find.byType(Scrollable);

//     if (scrollables.evaluate().isEmpty) {
//       break;
//     }

//     await tester.drag(
//       scrollables.first,
//       const Offset(0, -450),
//     );

//     await _pause(tester);
//   }

//   if (finder.evaluate().isEmpty) {
//     throw TestFailure(
//       'Élément introuvable après $maxScrolls défilements : $finder',
//     );
//   }
// }

// // ============================================================================
// // VÉRIFICATION DES BOUTONS DE GESTION DES DEMANDES
// // ============================================================================

// Finder _findActionButton(
//   String label,
// ) {
//   return find.ancestor(
//     of: find.text(label),
//     matching: find.byWidgetPredicate(
//       (widget) =>
//           widget is ElevatedButton ||
//           widget is TextButton ||
//           widget is OutlinedButton,
//     ),
//   );
// }

// bool? _buttonOnPressed(Widget widget) {
//   if (widget is ElevatedButton) {
//     return widget.onPressed != null;
//   }

//   if (widget is TextButton) {
//     return widget.onPressed != null;
//   }

//   if (widget is OutlinedButton) {
//     return widget.onPressed != null;
//   }

//   return null;
// }

// void _expectButtonEnabled(
//   WidgetTester tester,
//   String label,
// ) {
//   final buttonFinder = _findActionButton(label);

//   expect(
//     buttonFinder,
//     findsOneWidget,
//     reason: 'Le bouton "$label" doit être présent.',
//   );

//   final button = tester.widget<Widget>(
//     buttonFinder,
//   );

//   expect(
//     _buttonOnPressed(button),
//     isTrue,
//     reason: 'Le bouton "$label" doit être activé.',
//   );
// }

// void _expectButtonDisabled(
//   WidgetTester tester,
//   String label,
// ) {
//   final buttonFinder = _findActionButton(label);

//   expect(
//     buttonFinder,
//     findsOneWidget,
//     reason: 'Le bouton "$label" doit être présent.',
//   );

//   final button = tester.widget<Widget>(
//     buttonFinder,
//   );

//   expect(
//     _buttonOnPressed(button),
//     isFalse,
//     reason: 'Le bouton "$label" doit être désactivé.',
//   );
// }

// // ============================================================================
// // API ET DONNÉES
// // ============================================================================

// Map<String, dynamic> _findGroupByName(
//   List<dynamic> groups,
//   String groupName,
// ) {
//   for (final item in groups) {
//     if (item is Map) {
//       final group = Map<String, dynamic>.from(item);

//       if ((group['name'] ?? '').toString() == groupName) {
//         return group;
//       }
//     }
//   }

//   throw TestFailure(
//     'Groupe "$groupName" introuvable dans GET /groups.',
//   );
// }

// List<Map<String, dynamic>> _membersForPseudo(
//   List<dynamic> members,
//   String pseudo,
// ) {
//   return members
//       .whereType<Map>()
//       .map(
//         (member) => Map<String, dynamic>.from(member),
//       )
//       .where(
//         (member) =>
//             (member['pseudo'] ?? '').toString() == pseudo,
//       )
//       .toList();
// }

// int _toInt(dynamic value) {
//   if (value is int) {
//     return value;
//   }

//   if (value is num) {
//     return value.toInt();
//   }

//   final parsed = int.tryParse(
//     value?.toString() ?? '',
//   );

//   if (parsed == null) {
//     throw TestFailure(
//       'Impossible de convertir "$value" en identifiant numérique.',
//     );
//   }

//   return parsed;
// }

// bool _readBool(
//   Map<String, dynamic> data,
//   String camelCaseKey,
//   String snakeCaseKey,
// ) {
//   final value = data[camelCaseKey] ?? data[snakeCaseKey];

//   if (value is bool) {
//     return value;
//   }

//   if (value is num) {
//     return value != 0;
//   }

//   if (value is String) {
//     return value.toLowerCase() == 'true';
//   }

//   return false;
// }




import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'package:coop_loto_supa/main.dart' show MyApp;
import 'package:coop_loto_supa/services/api_service.dart';
import 'package:coop_loto_supa/services/auth_service.dart';

/// ============================================================================
/// PARCOURS 2 : DEMANDE D'ADHÉSION, VISIBILITÉ, ACCEPTATION ET PERMISSIONS
/// ============================================================================
///
/// BLOC 1 - CONDITIONS INITIALES
///
/// Voir le script SQL de préparation du Parcours 2.
///
/// COMPTES :
///
///   userTest
///     - Utilisateur normal.
///     - Aucune ligne Members pour groupTest.
///     - Aucun groupe accepté.
///
///   adminGlobalExterneTest
///     - Super-administrateur global.
///     - Non-membre de groupTest.
///
///   adminGlobalMembreTest
///     - Membre accepté de groupTest.
///     - Administrateur global : NON.
///     - Administrateur du groupe : NON.
///
///   adminGroupeTest
///     - Membre accepté de groupTest.
///     - Administrateur du groupe : OUI.
///
/// GROUPE :
///
///   groupTest
///     - Existe dans Groups.
///     - Identifiant récupéré dynamiquement.
///
/// MOTS DE PASSE :
///
///   --dart-define=TEST_USER_PASSWORD=...
///   --dart-define=TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD=...
///   --dart-define=TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD=...
///   --dart-define=TEST_ADMIN_GROUPE_PASSWORD=...
///
/// ============================================================================
///
/// BLOC 2 - DESCRIPTION DU TEST
///
/// ÉTAPE 1
///   userTest dépose une demande d'adhésion.
///   Vérification du statut pending côté interface et backend.
///
/// ÉTAPE 2
///   Vérification de la persistance de la demande.
///   Tentative de seconde demande.
///   Vérification de l'absence de doublon.
///
/// ÉTAPE 3
///   adminGlobalExterneTest consulte groupTest.
///   Vérification qu'un super-administrateur non-membre ne voit pas
///   les demandes dans le comportement actuel.
///
/// ÉTAPE 4
///   adminGlobalMembreTest consulte les demandes.
///   Vérification de la visibilité et de l'absence de droits d'action.
///
/// ÉTAPE 5
///   adminGroupeTest accepte la demande.
///   Vérification de l'adhésion et de l'auteur de l'action.
///
/// ÉTAPE 6
///   userTest retrouve groupTest dans Mes groupes.
///   Vérification de son adhésion définitive.
///
/// ============================================================================
///
/// BLOC 3 - SITUATION FINALE
///
/// BASE DE DONNÉES :
///
///   - userTest est membre accepté de groupTest.
///   - La demande n'est plus pending.
///   - Les adhésions des autres comptes sont inchangées.
///
/// SESSION LOCALE :
///
///   - userTest est déconnecté à la fin du test.
///   - Token supprimé.
///   - Pseudo supprimé.
///   - Indicateur super-administrateur désactivé.
///
/// RESTAURATION :
///
///   Exécuter le script SQL de nettoyage du Parcours 2 pour retrouver
///   l'état initial du Parcours 1.
///
/// ============================================================================

// ============================================================================
// CONSTANTES
// ============================================================================

const String _groupName = 'groupTest';

const String _userTest = 'userTest';
const String _adminGlobalExterneTest = 'adminGlobalExterneTest';
const String _adminGlobalMembreTest = 'adminGlobalMembreTest';
const String _adminGroupeTest = 'adminGroupeTest';

const String _userPassword =
    String.fromEnvironment('TEST_USER_PASSWORD');

const String _adminGlobalExternePassword =
    String.fromEnvironment('TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD');

const String _adminGlobalMembrePassword =
    String.fromEnvironment('TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD');

const String _adminGroupePassword =
    String.fromEnvironment('TEST_ADMIN_GROUPE_PASSWORD');

const Duration _uiPollInterval = Duration(milliseconds: 100);
const int _maxUiPolls = 200;

final ApiService _api = ApiService();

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
    'Parcours 2 - Demandes d’adhésion et permissions',
    (tester) async {

      // =====================================================================
      // VÉRIFICATION DES PARAMÈTRES
      // =====================================================================

      _checkPasswords();

      // =====================================================================
      // INITIALISATION
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint('[PARCOURS 2] DÉBUT');
      debugPrint('============================================================');

      debugPrint('[PARCOURS 2] Conditions initiales attendues :');
      debugPrint('  - userTest : utilisateur normal, non-membre ;');
      debugPrint('  - adminGlobalExterneTest : super-admin, non-membre ;');
      debugPrint('  - adminGlobalMembreTest : membre simple ;');
      debugPrint('  - adminGroupeTest : administrateur du groupe ;');
      debugPrint('  - groupTest : groupe existant ;');
      debugPrint('  - aucune demande préalable de userTest.');

      // Nettoyage de la session locale.
      await tester.runAsync(
        () => AuthService().clear(),
      );

      ApiService().clearToken();

      addTearDown(() async {
        await AuthService().clear();
        ApiService().clearToken();
      });

      final initialToken = await tester.runAsync(
        () => AuthService().getToken(),
      );

      expect(
        initialToken,
        isNull,
        reason: 'Aucun token ne doit être conservé au démarrage.',
      );

      await tester.pumpWidget(const MyApp());

      await _waitForLoginPage(tester);

      // =====================================================================
      // PRÉCONDITIONS MÉTIER
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 2][PRÉCONDITIONS] Vérification des données.',
      );

      final groups = await _fetchGroups(tester);

      final group = _findGroupByName(
        groups,
        _groupName,
      );

      final groupId = _toInt(group['id']);

      debugPrint(
        '[PARCOURS 2][PRÉCONDITIONS] '
        '$_groupName trouvé avec ID $groupId.',
      );

      // ---------------------------------------------------------------------
      // Connexion de userTest pour vérifier son état initial.
      // ---------------------------------------------------------------------

      await _loginForScenario(
        tester,
        _userTest,
        _userPassword,
      );

      final userProfile = await _fetchMe(tester);

      final userId = _toInt(userProfile['id']);

      expect(
        userProfile['pseudo']?.toString(),
        _userTest,
      );

      expect(
        _readBool(
          userProfile,
          'isSuperAdmin',
          'is_super_admin',
        ),
        isFalse,
        reason: 'userTest ne doit pas être super-administrateur.',
      );

      final initialMembers = await _fetchMembers(tester);

      expect(
        _membersForPseudo(initialMembers, _userTest),
        isEmpty,
        reason:
            'userTest ne doit posséder aucune ligne Members avant '
            'le début du scénario.',
      );

      final initialMyGroups = await _fetchMyGroups(tester);

      expect(
        initialMyGroups,
        isEmpty,
        reason:
            'userTest ne doit appartenir à aucun groupe accepté.',
      );

      debugPrint(
        '[PARCOURS 2][PRÉCONDITIONS] OK : '
        'userTest ID=$userId ; groupTest ID=$groupId ; '
        'aucune adhésion préalable.',
      );

      // =====================================================================
      // ÉTAPE 1 - DÉPOSER UNE DEMANDE D'ADHÉSION
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] DEMANDE D’ADHÉSION',
      );
      debugPrint('============================================================');

      // ---------------------------------------------------------------------
      // Ouvrir la recherche de groupes.
      // ---------------------------------------------------------------------

      await _openGroupSearch(tester);

      // ---------------------------------------------------------------------
      // Ouvrir la fiche publique de groupTest.
      // ---------------------------------------------------------------------

      await _openExactGroupCard(
        tester,
        _groupName,
      );

      await _waitForPublicGroupPage(tester);

      await _waitFor(
        tester,
        find.text('Groupe #$groupId'),
        description: 'Identifiant du groupe',
      );

      await _scrollToGroupStatus(tester);

      await _waitForGroupStatusVerification(tester);

      expect(
        find.text('Tu ne fais pas encore partie de ce groupe.'),
        findsOneWidget,
      );

      expect(
        find.text('Demander à rejoindre le groupe'),
        findsOneWidget,
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'userTest est bien affiché comme non-membre.',
      );

      // ---------------------------------------------------------------------
      // Déposer la demande.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'Clic sur Demander à rejoindre le groupe.',
      );

      await tester.tap(
        find.text('Demander à rejoindre le groupe'),
      );

      await tester.pump();

      // Attendre la réponse de l'application.
      await _waitFor(
        tester,
        find.text('Demande d’adhésion en attente'),
        description: 'Confirmation de la demande d’adhésion',
      );

      // ---------------------------------------------------------------------
      // Vérification backend.
      // ---------------------------------------------------------------------

      final membersAfterRequest = await _waitForMemberStatus(
        tester,
        groupId: groupId,
        pseudo: _userTest,
        expectedStatus: 'pending',
      );

      final userRowsAfterRequest = _membersForPseudo(
        membersAfterRequest,
        _userTest,
      );

      expect(
        userRowsAfterRequest.length,
        1,
        reason:
            'La demande doit créer exactement une ligne Members.',
      );

      expect(
        userRowsAfterRequest.single['request_status'],
        'pending',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] OK : demande enregistrée ; '
        'request_status = pending ; une seule ligne Members.',
      );

      // =====================================================================
      // ÉTAPE 2 - VÉRIFIER LA DEMANDE ET L'ABSENCE DE DOUBLON
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint(
        '[PARCOURS 2][ÉTAPE 2] PROTECTION CONTRE LES DOUBLONS',
      );
      debugPrint('============================================================');

      // ---------------------------------------------------------------------
      // Revenir à la recherche.
      // ---------------------------------------------------------------------

      await _tapBackButton(tester);

      await _openGroupSearch(tester);

      await _openExactGroupCard(
        tester,
        _groupName,
      );

      await _waitForPublicGroupPage(tester);

      await _scrollToGroupStatus(tester);

      // ---------------------------------------------------------------------
      // Vérifier que la demande est toujours enregistrée.
      // ---------------------------------------------------------------------

      final pendingMembers = await _fetchGroupMembers(
        tester,
        groupId,
      );

      final pendingUserRows = _membersForPseudo(
        pendingMembers,
        _userTest,
      );

      expect(
        pendingUserRows.length,
        1,
        reason:
            'La demande initiale doit toujours exister.',
      );

      expect(
        pendingUserRows.single['request_status'],
        'pending',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 2] '
        'La demande initiale est toujours pending.',
      );

      // ---------------------------------------------------------------------
      // Vérifier que le bouton de demande n'est plus disponible.
      // ---------------------------------------------------------------------

      expect(
        find.text('Demander à rejoindre le groupe'),
        findsNothing,
        reason:
            'Un utilisateur ayant déjà une demande pending ne doit '
            'pas pouvoir déposer une seconde demande depuis la fiche.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 2] '
        'OK : le bouton de nouvelle demande n’est plus disponible.',
      );

      // ---------------------------------------------------------------------
      // Tenter également une seconde demande via l'API.
      //
      // Cette vérification couvre la protection backend, indépendamment
      // de la protection de l'interface.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 2] '
        'Tentative d’une seconde demande via l’API.',
      );

      try {
        final duplicateResponse = await _requestToJoinGroup(
          tester,
          groupId,
        );

        debugPrint(
          '[PARCOURS 2][ÉTAPE 2] '
          'Réponse API de la seconde tentative : $duplicateResponse',
        );
      } catch (e) {
        debugPrint(
          '[PARCOURS 2][ÉTAPE 2] '
          'Seconde demande refusée par le backend : $e',
        );
      }

      // ---------------------------------------------------------------------
      // Vérification finale de l'absence de doublon.
      // ---------------------------------------------------------------------

      final membersAfterDuplicate = await _fetchGroupMembers(
        tester,
        groupId,
      );

      final userRowsAfterDuplicate = _membersForPseudo(
        membersAfterDuplicate,
        _userTest,
      );

      expect(
        userRowsAfterDuplicate.length,
        1,
        reason:
            'La seconde tentative ne doit pas créer de doublon.',
      );

      expect(
        userRowsAfterDuplicate.single['request_status'],
        'pending',
        reason:
            'La seconde tentative ne doit pas modifier le statut.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 2] OK : une seule demande pending '
        'existe toujours pour userTest.',
      );

      // =====================================================================
      // ÉTAPE 3 - SUPER-ADMINISTRATEUR GLOBAL NON-MEMBRE
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint(
        '[PARCOURS 2][ÉTAPE 3] SUPER-ADMINISTRATEUR EXTERNE',
      );
      debugPrint('============================================================');

      await _switchAccount(
        tester,
        _adminGlobalExterneTest,
        _adminGlobalExternePassword,
      );

      // ---------------------------------------------------------------------
      // Vérification du profil.
      // ---------------------------------------------------------------------

      final externalProfile = await _fetchMe(tester);

      final externalAdminId = _toInt(externalProfile['id']);

      expect(
        externalProfile['pseudo']?.toString(),
        _adminGlobalExterneTest,
      );

      expect(
        _readBool(
          externalProfile,
          'isSuperAdmin',
          'is_super_admin',
        ),
        isTrue,
        reason:
            'adminGlobalExterneTest doit être super-administrateur.',
      );

      final externalMembers = await _fetchMembers(tester);

      expect(
        _membersForPseudo(
          externalMembers,
          _adminGlobalExterneTest,
        ),
        isEmpty,
        reason:
            'adminGlobalExterneTest doit rester non-membre de groupTest.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 3] '
        'Super-administrateur confirmé ; ID=$externalAdminId ; '
        'non-membre de groupTest.',
      );

      // ---------------------------------------------------------------------
      // Ouverture du groupe.
      // ---------------------------------------------------------------------

      await _openGroupSearch(tester);

      await _openExactGroupCard(
        tester,
        _groupName,
      );

      await _waitForPublicGroupPage(tester);

      await _scrollToGroupStatus(tester);

      await _waitForGroupStatusVerification(tester);

      // ---------------------------------------------------------------------
      // Comportement actuel :
      // un super-administrateur non-membre ne voit pas les demandes.
      // ---------------------------------------------------------------------

      expect(
        find.text('Demandes d’adhésion'),
        findsNothing,
        reason:
            'Dans le comportement actuel, un super-admin non-membre '
            'ne voit pas les demandes du groupe.',
      );

      expect(
        find.text('Demandes en attente'),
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
        '[PARCOURS 2][ÉTAPE 3] OK : '
        'aucune demande visible ; aucun bouton Accepter ou Refuser.',
      );

      // ---------------------------------------------------------------------
      // Vérifier que la demande n'a pas été modifiée.
      // ---------------------------------------------------------------------

      final membersAfterExternalAdmin = await _fetchGroupMembers(
        tester,
        groupId,
      );

      final pendingAfterExternalAdmin = _membersForPseudo(
        membersAfterExternalAdmin,
        _userTest,
      );

      expect(
        pendingAfterExternalAdmin.length,
        1,
      );

      expect(
        pendingAfterExternalAdmin.single['request_status'],
        'pending',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 3] OK : la demande de userTest '
        'est toujours pending.',
      );

      // =====================================================================
      // ÉTAPE 4 - MEMBRE SIMPLE
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint(
        '[PARCOURS 2][ÉTAPE 4] MEMBRE SIMPLE DU GROUPE',
      );
      debugPrint('============================================================');

      await _switchAccount(
        tester,
        _adminGlobalMembreTest,
        _adminGlobalMembrePassword,
      );

      // ---------------------------------------------------------------------
      // Vérification du profil.
      // ---------------------------------------------------------------------

      final simpleMemberProfile = await _fetchMe(tester);

      expect(
        simpleMemberProfile['pseudo']?.toString(),
        _adminGlobalMembreTest,
      );

      expect(
        _readBool(
          simpleMemberProfile,
          'isSuperAdmin',
          'is_super_admin',
        ),
        isFalse,
        reason:
            'adminGlobalMembreTest ne doit pas être super-admin.',
      );

      final simpleMemberId = _toInt(
        simpleMemberProfile['id'],
      );

      // ---------------------------------------------------------------------
      // Vérification de l'adhésion.
      // ---------------------------------------------------------------------

      final simpleMemberRows = await _fetchMembers(
        tester,
      );

      final simpleMemberships = _membersForPseudo(
        simpleMemberRows,
        _adminGlobalMembreTest,
      ).where((member) {
        return _toInt(member['group']) == groupId;
      }).toList();

      expect(
        simpleMemberships.length,
        1,
        reason:
            'adminGlobalMembreTest doit avoir une seule adhésion '
            'à groupTest.',
      );

      expect(
        simpleMemberships.single['request_status'],
        'accepted',
      );

      expect(
        simpleMemberships.single['adminStatus'],
        isNot('accepted'),
        reason:
            'adminGlobalMembreTest doit être un membre simple.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 4] '
        'Membre simple confirmé ; ID=$simpleMemberId.',
      );

      // ---------------------------------------------------------------------
      // Ouvrir Mes groupes.
      // ---------------------------------------------------------------------

      await _openMyGroups(tester);

      await _openGroupFromMyGroups(
        tester,
        _groupName,
      );

      // ---------------------------------------------------------------------
      // Vérifier que la demande est consultable.
      // ---------------------------------------------------------------------

      await _waitFor(
        tester,
        find.text(_userTest),
        description: 'Demande de userTest dans la liste',
      );

      await _waitFor(
        tester,
        find.text('Demande d’adhésion en attente'),
        description: 'Statut pending de la demande',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 4] '
        'La demande de userTest est visible par le membre simple.',
      );

      // ---------------------------------------------------------------------
      // Vérifier que les actions sont interdites.
      // ---------------------------------------------------------------------

      _expectButtonDisabled(
        tester,
        'Accepter',
      );

      _expectButtonDisabled(
        tester,
        'Refuser',
      );

      expect(
        find.text(
          'Seuls les administrateurs du groupe et les superadministrateurs '
          'peuvent accepter ou refuser les demandes.',
        ),
        findsOneWidget,
        reason:
            'Le message expliquant les permissions doit être affiché.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 4] OK : '
        'demande consultable ; actions Accepter et Refuser désactivées.',
      );

      // ---------------------------------------------------------------------
      // Vérifier que la demande n'a pas été modifiée.
      // ---------------------------------------------------------------------

      final membersAfterSimpleMember = await _fetchGroupMembers(
        tester,
        groupId,
      );

      final pendingAfterSimpleMember = _membersForPseudo(
        membersAfterSimpleMember,
        _userTest,
      );

      expect(
        pendingAfterSimpleMember.single['request_status'],
        'pending',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 4] OK : la demande reste pending.',
      );

      // =====================================================================
      // ÉTAPE 5 - ACCEPTATION PAR L'ADMINISTRATEUR DU GROUPE
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] ACCEPTATION DE LA DEMANDE',
      );
      debugPrint('============================================================');

      await _switchAccount(
        tester,
        _adminGroupeTest,
        _adminGroupePassword,
      );

      // ---------------------------------------------------------------------
      // Vérification du profil et des droits.
      // ---------------------------------------------------------------------

      final groupAdminProfile = await _fetchMe(tester);

      final groupAdminId = _toInt(
        groupAdminProfile['id'],
      );

      expect(
        groupAdminProfile['pseudo']?.toString(),
        _adminGroupeTest,
      );

      expect(
        _readBool(
          groupAdminProfile,
          'isSuperAdmin',
          'is_super_admin',
        ),
        isFalse,
        reason:
            'adminGroupeTest n\'a pas besoin d\'être super-admin.',
      );

      // ---------------------------------------------------------------------
      // Vérification de son adhésion et de son rôle.
      // ---------------------------------------------------------------------

      final groupAdminRows = await _fetchMembers(tester);

      final groupAdminMemberships = _membersForPseudo(
        groupAdminRows,
        _adminGroupeTest,
      ).where((member) {
        return _toInt(member['group']) == groupId;
      }).toList();

      expect(
        groupAdminMemberships.length,
        1,
      );

      expect(
        groupAdminMemberships.single['request_status'],
        'accepted',
      );

      expect(
        groupAdminMemberships.single['adminStatus'],
        'accepted',
        reason:
            'adminGroupeTest doit être administrateur du groupe.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] '
        'Administrateur du groupe confirmé ; ID=$groupAdminId.',
      );

      // ---------------------------------------------------------------------
      // Accéder aux demandes depuis Mes groupes.
      // ---------------------------------------------------------------------

      await _openMyGroups(tester);

      await _openGroupFromMyGroups(
        tester,
        _groupName,
      );

      await _waitFor(
        tester,
        find.text(_userTest),
        description: 'Demande de userTest',
      );

      await _waitFor(
        tester,
        find.text('Demande d’adhésion en attente'),
        description: 'Demande en attente',
      );

      // ---------------------------------------------------------------------
      // Vérifier que l'administrateur peut accepter.
      // ---------------------------------------------------------------------

      _expectButtonEnabled(
        tester,
        'Accepter',
      );

      _expectButtonEnabled(
        tester,
        'Refuser',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] OK : '
        'les actions Accepter et Refuser sont disponibles.',
      );

      // ---------------------------------------------------------------------
      // Accepter la demande.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] Clic sur Accepter.',
      );

      await tester.tap(
        find.text('Accepter'),
      );

      await tester.pump();

      // ---------------------------------------------------------------------
      // Attendre la mise à jour réelle du backend.
      // ---------------------------------------------------------------------

      final membersAfterAcceptance = await _waitForMemberStatus(
        tester,
        groupId: groupId,
        pseudo: _userTest,
        expectedStatus: 'accepted',
      );

      final acceptedUserRows = _membersForPseudo(
        membersAfterAcceptance,
        _userTest,
      );

      expect(
        acceptedUserRows.length,
        1,
        reason:
            'L' 'acceptation ne doit pas créer de doublon.',
      );

      expect(
        acceptedUserRows.single['request_status'],
        'accepted',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] OK : '
        'request_status est passé de pending à accepted.',
      );

      // ---------------------------------------------------------------------
      // Vérification de l'identité de l'auteur de l'action.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] Vérification de l\'auteur '
        'de l\'acceptation.',
      );

      _verifyAcceptanceActor(
        acceptedUserRows.single,
        groupAdminId,
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] OK : '
        'l\auteur de l\'acceptation correspond à adminGroupeTest.',
      );

      // ---------------------------------------------------------------------
      // Vérifier que la demande n'est plus affichée en attente.
      // ---------------------------------------------------------------------

      await _waitFor(
        tester,
        find.text('Membres du groupe'),
        description: 'Page des membres après acceptation',
      );

      expect(
        find.text('Demande d\'adhésion en attente'),
        findsNothing,
        reason:
            'La demande acceptée ne doit plus apparaître comme pending.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 5] OK : '
        'la demande ne figure plus parmi les demandes en attente.',
      );

      // =====================================================================
      // ÉTAPE 6 - VÉRIFICATION DEPUIS userTest
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint(
        '[PARCOURS 2][ÉTAPE 6] VÉRIFICATION DE L’ADHÉSION',
      );
      debugPrint('============================================================');

      await _switchAccount(
        tester,
        _userTest,
        _userPassword,
      );

      // ---------------------------------------------------------------------
      // Vérifier le profil.
      // ---------------------------------------------------------------------

      final finalUserProfile = await _fetchMe(tester);

      expect(
        finalUserProfile['pseudo']?.toString(),
        _userTest,
      );

      expect(
        _toInt(finalUserProfile['id']),
        userId,
      );

      // ---------------------------------------------------------------------
      // Vérifier GET /my_groups.
      // ---------------------------------------------------------------------

      final myGroups = await _fetchMyGroups(tester);

      final matchingGroups = myGroups.where((item) {
        return item is Map &&
            (item['name'] ?? '').toString() == _groupName;
      }).toList();

      expect(
        matchingGroups.length,
        1,
        reason:
            'groupTest doit apparaître une seule fois dans Mes groupes.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 6] OK : '
        'groupTest présent dans GET /my_groups.',
      );

      // ---------------------------------------------------------------------
      // Vérifier la liste Mes groupes dans l'interface.
      // ---------------------------------------------------------------------

      await _openMyGroups(tester);

      await _waitFor(
        tester,
        find.text('Mes groupes'),
        description: 'Page Mes groupes',
      );

      await _openExactGroupCard(
        tester,
        _groupName,
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 6] OK : '
        'groupTest est visible et accessible depuis Mes groupes.',
      );

      // ---------------------------------------------------------------------
      // Vérifier le statut d'adhésion dans la base.
      // ---------------------------------------------------------------------

      final finalMembers = await _fetchGroupMembers(
        tester,
        groupId,
      );

      final finalUserRows = _membersForPseudo(
        finalMembers,
        _userTest,
      );

      expect(
        finalUserRows.length,
        1,
        reason:
            'userTest doit posséder exactement une ligne Members.',
      );

      expect(
        finalUserRows.single['request_status'],
        'accepted',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 6] OK : '
        'userTest est membre accepté de groupTest.',
      );

      // ---------------------------------------------------------------------
      // Vérifier que la demande pending a disparu.
      // ---------------------------------------------------------------------

      expect(
        find.text('Demande d’adhésion en attente'),
        findsNothing,
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 6] OK : '
        'aucune demande pending affichée pour userTest.',
      );

      // =====================================================================
      // VÉRIFICATION DES AUTRES ADHÉSIONS
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 2][VÉRIFICATION FINALE] '
        'Contrôle des autres adhésions.',
      );

      final finalGroupMembers = await _fetchGroupMembers(
        tester,
        groupId,
      );

      _expectMembership(
        finalGroupMembers,
        pseudo: _adminGlobalMembreTest,
        groupId: groupId,
        requestStatus: 'accepted',
        adminStatus: null,
      );

      _expectMembership(
        finalGroupMembers,
        pseudo: _adminGroupeTest,
        groupId: groupId,
        requestStatus: 'accepted',
        adminStatus: 'accepted',
      );

      _expectMembership(
        finalGroupMembers,
        pseudo: _userTest,
        groupId: groupId,
        requestStatus: 'accepted',
        adminStatus: null,
      );

      expect(
        _membersForPseudo(
          finalGroupMembers,
          _adminGlobalExterneTest,
        ).where(
          (member) => _toInt(member['group']) == groupId,
        ),
        isEmpty,
        reason:
            'adminGlobalExterneTest doit rester non-membre.',
      );

      debugPrint(
        '[PARCOURS 2][VÉRIFICATION FINALE] OK : '
        'les adhésions des autres comptes sont inchangées.',
      );

      // =====================================================================
      // DÉCONNEXION FINALE
      // =====================================================================

      debugPrint('');
      debugPrint(
        '[PARCOURS 2][NETTOYAGE] Déconnexion de userTest.',
      );

      await _returnHome(tester);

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
        reason: 'Le token doit être supprimé.',
      );

      expect(
        finalPseudo,
        isNull,
        reason: 'Le pseudo doit être supprimé.',
      );

      expect(
        finalIsSuperAdmin,
        isFalse,
        reason: 'Le statut super-admin doit être désactivé.',
      );

      ApiService().clearToken();

      expect(
        find.text('Login'),
        findsOneWidget,
      );

      // =====================================================================
      // FIN
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint('[PARCOURS 2] TERMINÉ AVEC SUCCÈS');
      debugPrint('============================================================');

      debugPrint('[PARCOURS 2] État final :');
      debugPrint('  - userTest est membre accepté de groupTest ;');
      debugPrint('  - la demande est acceptée ;');
      debugPrint('  - l\'auteur de l\'acceptation est vérifié ;');
      debugPrint('  - les autres adhésions sont inchangées ;');
      debugPrint('  - application sur Login ;');
      debugPrint('  - token local supprimé.');

      debugPrint('');
      debugPrint(
        '[PARCOURS 2] ATTENTION : exécuter maintenant le script SQL '
        'de restauration du Parcours 2.',
      );

      debugPrint('============================================================');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

// ============================================================================
// VALIDATION DES VARIABLES D'ENVIRONNEMENT
// ============================================================================

void _checkPasswords() {
  final missing = <String>[];

  if (_userPassword.isEmpty) {
    missing.add('TEST_USER_PASSWORD');
  }

  if (_adminGlobalExternePassword.isEmpty) {
    missing.add('TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD');
  }

  if (_adminGlobalMembrePassword.isEmpty) {
    missing.add('TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD');
  }

  if (_adminGroupePassword.isEmpty) {
    missing.add('TEST_ADMIN_GROUPE_PASSWORD');
  }

  if (missing.isNotEmpty) {
    throw StateError(
      'Variables --dart-define manquantes : ${missing.join(', ')}',
    );
  }
}

// ============================================================================
// ATTENTES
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

Future<void> _pause(
  WidgetTester tester, {
  int seconds = 1,
}) async {
  await tester.pump(
    Duration(seconds: seconds),
  );

  await tester.runAsync(
    () => Future<void>.delayed(
      Duration(seconds: seconds),
    ),
  );

  await tester.pump();
}

Future<void> _waitForLoginPage(
  WidgetTester tester,
) async {
  await _waitFor(
    tester,
    find.text('Login'),
    description: 'Titre de la page Login',
  );

  await _waitFor(
    tester,
    find.text('Se connecter'),
    description: 'Bouton Se connecter après chargement de LoginPage',
  );

  expect(
    find.byType(TextField),
    findsNWidgets(2),
  );

  expect(
    find.text('Se connecter'),
    findsOneWidget,
  );
}

Future<void> _waitForHomePage(
  WidgetTester tester,
) async {
  await _waitFor(
    tester,
    find.textContaining(
      'Coop Loto',
      findRichText: true,
    ),
    description: 'Accueil Coop Loto',
  );
}

// ============================================================================
// APPELS API
// ============================================================================

Future<T> _runApi<T>(
  WidgetTester tester,
  Future<T> Function() callback,
) async {
  final result = await tester.runAsync<T>(callback);

  if (result == null) {
    throw StateError(
      'Un appel API a retourné null.',
    );
  }

  return result;
}

Future<Map<String, dynamic>> _fetchMe(
  WidgetTester tester,
) {
  return _runApi(
    tester,
    () => _api.fetchMe(),
  );
}

Future<List<dynamic>> _fetchGroups(
  WidgetTester tester,
) {
  return _runApi(
    tester,
    () => _api.fetchGroups(),
  );
}

Future<List<dynamic>> _fetchMembers(
  WidgetTester tester,
) {
  return _runApi(
    tester,
    () => _api.fetchMembers(),
  );
}

Future<List<dynamic>> _fetchGroupMembers(
  WidgetTester tester,
  int groupId,
) {
  return _runApi(
    tester,
    () => _api.fetchGroupMembers(groupId),
  );
}

Future<List<dynamic>> _fetchMyGroups(
  WidgetTester tester,
) {
  return _runApi(
    tester,
    () => _api.fetchMyGroups(),
  );
}

Future<dynamic> _requestToJoinGroup(
  WidgetTester tester,
  int groupId,
) {
  return _runApi(
    tester,
    () => _api.requestToJoinGroup(groupId),
  );
}

// ============================================================================
// ATTENTE DE MISE À JOUR DU BACKEND
// ============================================================================

/// Interroge régulièrement le backend jusqu'à ce que le statut attendu
/// soit réellement enregistré.
///
/// Cela évite de supposer qu'une attente fixe de deux secondes suffit
/// pour que la requête soit terminée.

Future<List<dynamic>> _waitForMemberStatus(
  WidgetTester tester, {
  required int groupId,
  required String pseudo,
  required String expectedStatus,
}) async {
  debugPrint(
    '[API] Attente du statut "$expectedStatus" '
    'pour $pseudo dans le groupe $groupId.',
  );

  for (var attempt = 1; attempt <= 30; attempt++) {
    final members = await _fetchGroupMembers(
      tester,
      groupId,
    );

    final rows = _membersForPseudo(
      members,
      pseudo,
    ).where((member) {
      return _toInt(member['group']) == groupId;
    }).toList();

    if (rows.length == 1 &&
        rows.single['request_status'] == expectedStatus) {
      debugPrint(
        '[API] Statut "$expectedStatus" confirmé '
        'après $attempt vérification(s).',
      );

      return members;
    }

    debugPrint(
      '[API] Tentative $attempt/30 : '
      'statut actuel = '
      '${rows.isEmpty ? "aucune ligne" : rows.first['request_status']}',
    );

    await tester.runAsync(
      () => Future<void>.delayed(
        const Duration(milliseconds: 500),
      ),
    );
  }

  throw TestFailure(
    "Le backend n\'a pas enregistré le statut '$expectedStatus' "
    "pour $pseudo dans le groupe $groupId après 15 secondes.",
  );
}

// ============================================================================
// AUTHENTIFICATION
// ============================================================================

Future<void> _loginForScenario(
  WidgetTester tester,
  String pseudo,
  String password,
) async {
  debugPrint('');
  debugPrint(
    '[PARCOURS 2][COMPTE] Connexion de $pseudo.',
  );

  await _waitForLoginPage(tester);

  // IMPORTANT :
  // On attend explicitement la fin du chargement de LoginPage.
  // Le bouton peut initialement être remplacé par un CircularProgressIndicator.

  await _waitFor(
    tester,
    find.text('Se connecter'),
    description: 'Bouton de connexion prêt pour $pseudo',
  );

  final fields = find.byType(TextField);

  expect(
    fields,
    findsNWidgets(2),
  );

  await tester.enterText(
    fields.at(0),
    pseudo,
  );

  await tester.enterText(
    fields.at(1),
    password,
  );

  debugPrint(
    '[PARCOURS 2][COMPTE] Identifiants saisis pour $pseudo.',
  );

  await tester.tap(
    find.text('Se connecter'),
    warnIfMissed: true,
  );

  await tester.pump();

  await _waitForHomePage(tester);

  final profile = await _fetchMe(tester);

  expect(
    profile['pseudo']?.toString(),
    pseudo,
    reason: 'Le compte connecté doit être $pseudo.',
  );

  debugPrint(
    '[PARCOURS 2][COMPTE] $pseudo connecté et confirmé par /me.',
  );
}

Future<void> _switchAccount(
  WidgetTester tester,
  String pseudo,
  String password,
) async {
  debugPrint('');
  debugPrint(
    '[PARCOURS 2][COMPTE] Changement vers $pseudo.',
  );

  await _returnHome(tester);

  await _logoutFromHome(tester);

  final token = await tester.runAsync(
    () => AuthService().getToken(),
  );

  expect(
    token,
    isNull,
    reason:
        'Le token du compte précédent doit être supprimé.',
  );

  ApiService().clearToken();

  await _loginForScenario(
    tester,
    pseudo,
    password,
  );
}

Future<void> _logoutFromHome(
  WidgetTester tester,
) async {
  await _waitForHomePage(tester);

  final popupMenu = find.byType(
    PopupMenuButton<String>,
  );

  expect(
    popupMenu,
    findsOneWidget,
    reason:
        'Le menu des paramètres doit être présent sur HomePage.',
  );

  debugPrint(
    '[PARCOURS 2][COMPTE] Ouverture du menu des paramètres.',
  );

  await tester.tap(popupMenu);

  await tester.pump();

  await _waitFor(
    tester,
    find.text('Se déconnecter'),
    description: 'Option Se déconnecter',
  );

  await tester.tap(
    find.text('Se déconnecter'),
  );

  await tester.pump();

  await _waitForLoginPage(tester);

  final token = await tester.runAsync(
    () => AuthService().getToken(),
  );

  expect(
    token,
    isNull,
    reason:
        'Le token doit être supprimé après la déconnexion.',
  );

  debugPrint(
    '[PARCOURS 2][COMPTE] Déconnexion effectuée.',
  );
}

// ============================================================================
// NAVIGATION ET RETOUR À L'ACCUEIL
// ============================================================================

Future<void> _tapBackButton(
  WidgetTester tester,
) async {
  final backIcon = find.descendant(
    of: find.byType(AppBar),
    matching: find.byIcon(Icons.arrow_back),
  );

  expect(
    backIcon,
    findsWidgets,
    reason: 'Aucune icône de retour trouvée.',
  );

  await tester.tap(backIcon.first);

  await tester.pump();

  debugPrint('[NAVIGATION] Retour effectué.');
}

Future<void> _returnHome(
  WidgetTester tester,
) async {
  final homeFinder = find.textContaining(
    'Coop Loto',
    findRichText: true,
  );

  for (var attempt = 0; attempt < 5; attempt++) {
    if (homeFinder.evaluate().isNotEmpty) {
      debugPrint('[NAVIGATION] Retour à HomePage confirmé.');
      return;
    }

    final backIcon = find.descendant(
      of: find.byType(AppBar),
      matching: find.byIcon(Icons.arrow_back),
    );

    if (backIcon.evaluate().isEmpty) {
      throw TestFailure(
        'Impossible de revenir à HomePage : '
        'aucune icône de retour disponible.',
      );
    }

    debugPrint(
      '[NAVIGATION] Retour arrière ${attempt + 1}/5.',
    );

    await tester.tap(backIcon.first);

    await tester.pump();

    await tester.runAsync(
      () => Future<void>.delayed(
        const Duration(milliseconds: 200),
      ),
    );
  }

  await _waitForHomePage(tester);
}

Future<void> _tapBottomNavigationItem(
  WidgetTester tester,
  String label,
) async {
  debugPrint(
    '[NAVIGATION] Ouverture de l’onglet "$label".',
  );

  final item = find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );

  await _waitFor(
    tester,
    item,
    description: 'Onglet $label',
  );

  await tester.ensureVisible(item);

  await tester.pumpAndSettle();

  await tester.tap(item);

  await tester.pumpAndSettle();

  debugPrint(
    '[NAVIGATION] Onglet "$label" ouvert.',
  );
}

// ============================================================================
// RECHERCHE DE GROUPES
// ============================================================================

Future<void> _openGroupSearch(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Ouverture de la recherche.',
  );

  await _tapBottomNavigationItem(
    tester,
    'Recherche',
  );

  await _waitFor(
    tester,
    find.text('Tous les groupes'),
    description: 'Liste de tous les groupes',
  );

  final searchField = find.byType(TextField);

  await _waitFor(
    tester,
    searchField,
    description: 'Champ de recherche',
  );

  expect(
    searchField,
    findsOneWidget,
  );

  debugPrint(
    '[GROUPES] Recherche de $_groupName.',
  );

  await tester.enterText(
    searchField,
    _groupName,
  );

  await tester.pump();

  await _waitFor(
    tester,
    find.text(
      _groupName,
      skipOffstage: false,
    ),
    description: 'Résultat $_groupName',
  );

  // Fermer le clavier en touchant le titre.
  await tester.tap(
    find.text('Découvrir les groupes'),
  );

  await tester.pump();

  debugPrint(
    '[GROUPES] Recherche terminée : $_groupName.',
  );
}

/// Recherche la carte du groupe par son nom exact.
/// Le défilement est effectué si la carte n'est pas visible.

Future<void> _openExactGroupCard(
  WidgetTester tester,
  String groupName,
) async {
  debugPrint('');
  debugPrint(
    '[GROUPES] Recherche de la carte exacte "$groupName".',
  );

  final groupFinder = find.text(
    groupName,
    skipOffstage: false,
  );

  await _waitFor(
    tester,
    groupFinder,
    description: 'Carte du groupe $groupName',
  );

  final scrollableFinder = find.ancestor(
    of: groupFinder,
    matching: find.byType(Scrollable),
  );

  expect(
    scrollableFinder,
    findsWidgets,
    reason:
        'La liste contenant $groupName doit être scrollable.',
  );

  await tester.scrollUntilVisible(
    groupFinder,
    300,
    scrollable: scrollableFinder.first,
    maxScrolls: 30,
  );

  await tester.pumpAndSettle();

  expect(
    groupFinder,
    findsOneWidget,
    reason:
        'Le groupe $groupName doit être visible après défilement.',
  );

  debugPrint(
    '[GROUPES] Carte "$groupName" trouvée.',
  );

  await tester.tap(groupFinder);

  await tester.pump();

  debugPrint(
    '[GROUPES] Clic sur "$groupName".',
  );
}

// ============================================================================
// PAGE PUBLIQUE D'UN GROUPE
// ============================================================================

Future<void> _waitForPublicGroupPage(
  WidgetTester tester,
) async {
  await _waitFor(
    tester,
    find.text('Présentation du groupe'),
    description: 'Présentation du groupe',
  );
}

Future<void> _scrollToGroupStatus(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Recherche de la section Ton statut.',
  );

  final statusFinder = find.text(
    'Ton statut',
    skipOffstage: false,
  );

  final scrollables = find.byType(Scrollable);

  expect(
    scrollables,
    findsWidgets,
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
    description: 'Section Ton statut',
  );

  debugPrint(
    '[GROUPES] Section Ton statut visible.',
  );
}

Future<void> _waitForGroupStatusVerification(
  WidgetTester tester,
) async {
  await _waitFor(
    tester,
    find.text('Tu ne fais pas encore partie de ce groupe.'),
    description: 'Statut non-membre',
  );

  debugPrint(
    '[GROUPES] Statut non-membre confirmé.',
  );
}

// ============================================================================
// MES GROUPES
// ============================================================================

Future<void> _openMyGroups(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Ouverture de Mes groupes.',
  );

  await _tapBottomNavigationItem(
    tester,
    'Groupes',
  );

  await _waitFor(
    tester,
    find.text('Mes groupes'),
    description: 'Page Mes groupes',
  );
}

Future<void> _openGroupFromMyGroups(
  WidgetTester tester,
  String groupName,
) async {
  debugPrint(
    '[GROUPES] Ouverture de $groupName depuis Mes groupes.',
  );

  await _openExactGroupCard(
    tester,
    groupName,
  );

  await _waitFor(
    tester,
    find.text('Membres du groupe'),
    description: 'Section Membres du groupe',
  );

  await _waitFor(
    tester,
    find.text('Demandes en attente'),
    description: 'Section Demandes en attente',
  );

  debugPrint(
    '[GROUPES] Page de gestion de $groupName ouverte.',
  );
}

// ============================================================================
// VÉRIFICATION DES BOUTONS
// ============================================================================

Finder _findActionButton(
  String label,
) {
  return find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is ElevatedButton ||
          widget is TextButton ||
          widget is OutlinedButton,
    ),
  );
}

bool? _buttonOnPressed(Widget widget) {
  if (widget is ElevatedButton) {
    return widget.onPressed != null;
  }

  if (widget is TextButton) {
    return widget.onPressed != null;
  }

  if (widget is OutlinedButton) {
    return widget.onPressed != null;
  }

  return null;
}

void _expectButtonEnabled(
  WidgetTester tester,
  String label,
) {
  final buttonFinder = _findActionButton(label);

  expect(
    buttonFinder,
    findsOneWidget,
    reason: 'Le bouton "$label" doit être présent.',
  );

  final button = tester.widget<Widget>(
    buttonFinder,
  );

  expect(
    _buttonOnPressed(button),
    isTrue,
    reason: 'Le bouton "$label" doit être activé.',
  );
}

void _expectButtonDisabled(
  WidgetTester tester,
  String label,
) {
  final buttonFinder = _findActionButton(label);

  expect(
    buttonFinder,
    findsOneWidget,
    reason: 'Le bouton "$label" doit être présent.',
  );

  final button = tester.widget<Widget>(
    buttonFinder,
  );

  expect(
    _buttonOnPressed(button),
    isFalse,
    reason: 'Le bouton "$label" doit être désactivé.',
  );
}

// ============================================================================
// DONNÉES ET VÉRIFICATIONS MÉTIER
// ============================================================================

Map<String, dynamic> _findGroupByName(
  List<dynamic> groups,
  String groupName,
) {
  for (final item in groups) {
    if (item is Map) {
      final group = Map<String, dynamic>.from(item);

      if (group['name']?.toString() == groupName) {
        return group;
      }
    }
  }

  throw TestFailure(
    'Groupe "$groupName" introuvable dans GET /groups.',
  );
}

List<Map<String, dynamic>> _membersForPseudo(
  List<dynamic> members,
  String pseudo,
) {
  return members
      .whereType<Map>()
      .map(
        (member) => Map<String, dynamic>.from(member),
      )
      .where(
        (member) =>
            member['pseudo']?.toString() == pseudo,
      )
      .toList();
}

int _toInt(dynamic value) {
  if (value is int) {
    return value;
  }

  if (value is num) {
    return value.toInt();
  }

  final parsed = int.tryParse(
    value?.toString() ?? '',
  );

  if (parsed == null) {
    throw TestFailure(
      'Impossible de convertir "$value" en identifiant numérique.',
    );
  }

  return parsed;
}

bool _readBool(
  Map<String, dynamic> data,
  String camelCaseKey,
  String snakeCaseKey,
) {
  final value = data[camelCaseKey] ?? data[snakeCaseKey];

  if (value is bool) {
    return value;
  }

  if (value is num) {
    return value != 0;
  }

  if (value is String) {
    return value.toLowerCase() == 'true';
  }

  return false;
}

void _expectMembership(
  List<dynamic> members, {
  required String pseudo,
  required int groupId,
  required String requestStatus,
  required String? adminStatus,
}) {
  final rows = _membersForPseudo(
    members,
    pseudo,
  ).where((member) {
    return _toInt(member['group']) == groupId;
  }).toList();

  expect(
    rows.length,
    1,
    reason:
        '$pseudo doit posséder exactement une adhésion à groupTest.',
  );

  expect(
    rows.single['request_status'],
    requestStatus,
    reason:
        'Statut incorrect pour $pseudo.',
  );

  if (adminStatus != null) {
    expect(
      rows.single['adminStatus'],
      adminStatus,
      reason:
          'Statut administrateur incorrect pour $pseudo.',
    );
  }
}

// ============================================================================
// VÉRIFICATION DE L'AUTEUR DE L'ACCEPTATION
// ============================================================================

/// Recherche le champ d'identification de l'administrateur ayant accepté
/// la demande.
///
/// Les noms possibles sont regroupés ici car le champ exact doit
/// correspondre à celui exposé par le backend.

void _verifyAcceptanceActor(
  Map<String, dynamic> acceptedMembership,
  int expectedAdminId,
) {
  const actorKeys = [
    'accepted_by',
    'acceptedBy',
    'approved_by',
    'approvedBy',
    'action_by',
    'actionBy',
    'added_by',
    'addedBy',
  ];

  dynamic actorValue;

  String? detectedKey;

  for (final key in actorKeys) {
    if (acceptedMembership.containsKey(key) &&
        acceptedMembership[key] != null) {
      actorValue = acceptedMembership[key];
      detectedKey = key;
      break;
    }
  }

  if (detectedKey == null) {
    debugPrint(
      '[API][ATTRIBUTION] Champs disponibles : '
      '${acceptedMembership.keys.toList()}',
    );

    throw TestFailure(
      'Impossible de vérifier l’auteur de l’acceptation : '
      'aucun champ reconnu parmi ${actorKeys.join(', ')}. '
      'Vérifier le nom exact du champ exposé par le backend.',
    );
  }

  expect(
    _toInt(actorValue),
    expectedAdminId,
    reason:
        'L’auteur de l’acceptation doit être adminGroupeTest '
        '(ID=$expectedAdminId), champ détecté : $detectedKey.',
  );

  debugPrint(
    '[API][ATTRIBUTION] Auteur confirmé : '
    '$detectedKey = $actorValue.',
  );
}
