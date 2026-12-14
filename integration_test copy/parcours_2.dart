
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
/// CONDITIONS INITIALES :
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
/// VARIABLES :
///
///   --dart-define=TEST_USER_PASSWORD=...
///   --dart-define=TEST_ADMIN_GLOBAL_EXTERNE_PASSWORD=...
///   --dart-define=TEST_ADMIN_GLOBAL_MEMBRE_PASSWORD=...
///   --dart-define=TEST_ADMIN_GROUPE_PASSWORD=...
///
/// ÉTAPES :
///
///   1. userTest dépose une demande d'adhésion.
///   2. Vérification de la persistance et de l'absence de doublon.
///   3. Vérification de la visibilité pour un super-admin non-membre.
///   4. Vérification des permissions d'un membre simple.
///   5. Acceptation par l'administrateur du groupe.
///   6. Vérification de l'adhésion définitive par userTest.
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
      debugPrint('[PARCOURS 2][ÉTAPE 1] DEMANDE D’ADHÉSION');
      debugPrint('============================================================');

      // Comme dans Parcours 1 :
      // on ouvre Recherche, on attend Tous les groupes,
      // puis on cherche directement la carte par son nom exact.
      await _openGroupSearch(tester);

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

      // // ---------------------------------------------------------------------
      // // Déposer la demande.
      // // ---------------------------------------------------------------------

      // debugPrint(
      //   '[PARCOURS 2][ÉTAPE 1] '
      //   'Clic sur Demander à rejoindre le groupe.',
      // );

      // await tester.tap(
      //   find.text('Demander à rejoindre le groupe'),
      // );

      // await tester.pump();

      // await _waitFor(
      //   tester,
      //   find.text('Demande d’adhésion en attente'),
      //   description: 'Confirmation de la demande d’adhésion',
      // );

      // // ---------------------------------------------------------------------
      // // Vérification backend.
      // // ---------------------------------------------------------------------

      // final membersAfterRequest = await _waitForMemberStatus(
      //   tester,
      //   groupId: groupId,
      //   pseudo: _userTest,
      //   expectedStatus: 'pending',
      // );

      // final userRowsAfterRequest = _membersForPseudo(
      //   membersAfterRequest,
      //   _userTest,
      // );

      // expect(
      //   userRowsAfterRequest.length,
      //   1,
      //   reason:
      //       'La demande doit créer exactement une ligne Members.',
      // );

      // expect(
      //   userRowsAfterRequest.single['request_status'],
      //   'pending',
      // );

      // debugPrint(
      //   '[PARCOURS 2][ÉTAPE 1] OK : demande enregistrée ; '
      //   'request_status = pending ; une seule ligne Members.',
      // );

      // ---------------------------------------------------------------------
      // Déposer la demande.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'Clic sur Demander à rejoindre le groupe.',
      );

      final requestButton = find.text(
        'Demander à rejoindre le groupe',
      );

      await _waitFor(
        tester,
        requestButton,
        description: 'Bouton de demande d’adhésion',
      );

      await tester.tap(requestButton);

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'Clic effectué ; attente de la confirmation.',
      );

      // Le statut doit devenir pending dans l'interface.
      await _waitFor(
        tester,
        find.text('Ta demande est en cours de traitement.'),
        description: 'Statut de demande en attente',
      );

      // Le bouton doit également refléter le nouveau statut.
      await _waitFor(
        tester,
        find.text('Demande en attente'),
        description: 'Bouton Demande en attente',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'OK : l’interface confirme la demande en attente.',
      );

      // ---------------------------------------------------------------------
      // Laisser le SnackBar disparaître.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'Attente de la disparition du SnackBar.',
      );

      await tester.pump(const Duration(seconds: 5));

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'Attente terminée.',
      );

      // ---------------------------------------------------------------------
      // Vérification backend.
      // ---------------------------------------------------------------------

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'Vérification de la demande dans Members.',
      );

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
        reason:
            'La ligne Members doit avoir request_status = pending.',
      );

      debugPrint(
        '[PARCOURS 2][ÉTAPE 1] '
        'OK : demande enregistrée dans Members ; '
        'request_status = pending ; une seule ligne.',
      );

      // =====================================================================
      // ÉTAPE 2 - VÉRIFIER LA DEMANDE ET L'ABSENCE DE DOUBLON
      // =====================================================================

      debugPrint('');
      debugPrint('============================================================');
      debugPrint('[PARCOURS 2][ÉTAPE 2] PROTECTION CONTRE LES DOUBLONS');
      debugPrint('============================================================');

      // Retour à la liste des groupes disponibles.
      await _tapBackButton(tester);

      await _waitFor(
        tester,
        find.text('Tous les groupes'),
        description: 'Retour à la liste des groupes disponibles',
      );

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
        reason: 'La demande initiale doit toujours exister.',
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
      // Tenter une seconde demande via l'API.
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
        reason: 'La seconde tentative ne doit pas créer de doublon.',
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
      debugPrint('[PARCOURS 2][ÉTAPE 3] SUPER-ADMINISTRATEUR EXTERNE');
      debugPrint('============================================================');

      await _switchAccount(
        tester,
        _adminGlobalExterneTest,
        _adminGlobalExternePassword,
      );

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
      // Ouverture du groupe, avec la même méthode que Parcours 1.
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
      debugPrint('[PARCOURS 2][ÉTAPE 4] MEMBRE SIMPLE DU GROUPE');
      debugPrint('============================================================');

      await _switchAccount(
        tester,
        _adminGlobalMembreTest,
        _adminGlobalMembrePassword,
      );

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

      final simpleMemberId = _toInt(simpleMemberProfile['id']);

      // ---------------------------------------------------------------------
      // Vérification de l'adhésion.
      // ---------------------------------------------------------------------

      final simpleMemberRows = await _fetchMembers(tester);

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
      // Ouvrir Mes groupes et accéder à groupTest.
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

      _expectButtonDisabled(tester, 'Accepter');
      _expectButtonDisabled(tester, 'Refuser');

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
        pendingAfterSimpleMember.length,
        1,
        reason:
            'La demande de userTest doit toujours exister.',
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
      debugPrint('[PARCOURS 2][ÉTAPE 5] ACCEPTATION DE LA DEMANDE');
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
      final groupAdminId = _toInt(groupAdminProfile['id']);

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

      _expectButtonEnabled(tester, 'Accepter');
      _expectButtonEnabled(tester, 'Refuser');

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
        reason: 'L’acceptation ne doit pas créer de doublon.',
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
        'l’auteur de l’acceptation correspond à adminGroupeTest.',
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
        find.text('Demande d’adhésion en attente'),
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
      debugPrint('[PARCOURS 2][ÉTAPE 6] VÉRIFICATION DE L’ADHÉSION');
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
      debugPrint('  - l’auteur de l’acceptation est vérifié ;');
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
    "Le backend n'a pas enregistré le statut '$expectedStatus' "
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
    reason: 'Le token du compte précédent doit être supprimé.',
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
    reason: 'Le token doit être supprimé après la déconnexion.',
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

/// Ouvre l'onglet Recherche comme dans le Parcours 1.
///
/// IMPORTANT :
/// - Ne saisit rien dans le champ de recherche.
/// - Ne filtre pas la liste.
/// - Attend simplement que la liste complète soit affichée.
/// - Si l'on est déjà sur cette page après un retour arrière,
///   ne reclique pas sur l'onglet Recherche.

Future<void> _openGroupSearch(
  WidgetTester tester,
) async {
  debugPrint(
    '[GROUPES] Ouverture de la liste des groupes disponibles.',
  );

  final allGroupsFinder = find.text('Tous les groupes');

  if (allGroupsFinder.evaluate().isEmpty) {
    await _tapBottomNavigationItem(
      tester,
      'Recherche',
    );
  } else {
    debugPrint(
      '[GROUPES] Déjà sur la page Recherche.',
    );
  }

  await _waitFor(
    tester,
    allGroupsFinder,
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
}

/// Recherche et ouvre une carte par son nom exact.
///
/// Le Finder transmis à scrollUntilVisible est volontairement limité
/// à une seule occurrence avec .first.
///
/// C'est important : scrollUntilVisible utilise en interne
/// WidgetController.element(), qui exige un Finder unique.
/// Un Finder contenant plusieurs Text identiques provoque :
/// Bad state: Too many elements.
///
/// On conserve la même stratégie que le Parcours 1 :
/// - find.text avec le nom exact ;
/// - recherche du Scrollable parent ;
/// - scrollUntilVisible ;
/// - vérification de l'unicité ;
/// - clic sur le texte du groupe.

Future<void> _openExactGroupCard(
  WidgetTester tester,
  String groupName,
) async {
  debugPrint('');
  debugPrint(
    '[GROUPES] Recherche de la carte exacte "$groupName".',
  );

  final matchingGroupNames = find.text(
    groupName,
    skipOffstage: false,
  );

  await _waitFor(
    tester,
    matchingGroupNames,
    description: 'Carte du groupe $groupName',
  );

  debugPrint(
    '[GROUPES] Nombre de textes "$groupName" trouvés : '
    '${matchingGroupNames.evaluate().length}',
  );

  // On ne transmet jamais un Finder potentiellement multiple
  // à scrollUntilVisible.
  final groupNameFinder = matchingGroupNames.first;

  final scrollableAncestors = find.ancestor(
    of: groupNameFinder,
    matching: find.byType(Scrollable),
  );

  expect(
    scrollableAncestors,
    findsWidgets,
    reason:
        'La liste contenant $groupName doit posséder un Scrollable parent.',
  );

  debugPrint(
    '[GROUPES] Nombre de Scrollable parents : '
    '${scrollableAncestors.evaluate().length}',
  );

  // Même principe que dans Parcours 1 :
  // on utilise le premier Scrollable parent.
  final scrollableFinder = scrollableAncestors.first;

  await tester.scrollUntilVisible(
    groupNameFinder,
    300,
    scrollable: scrollableFinder,
    maxScrolls: 30,
  );

  await tester.pumpAndSettle();

  expect(
    groupNameFinder,
    findsOneWidget,
    reason:
        'Le groupe $groupName doit être visible après défilement.',
  );

  debugPrint(
    '[GROUPES] Carte "$groupName" trouvée et visible.',
  );

  await tester.tap(
    groupNameFinder,
    warnIfMissed: true,
  );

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

  final statusMatches = find.text(
    'Ton statut',
    skipOffstage: false,
  );

  await _waitFor(
    tester,
    statusMatches,
    description: 'Section Ton statut',
  );

  final statusFinder = statusMatches.first;
  final scrollables = find.byType(Scrollable);

  expect(
    scrollables,
    findsWidgets,
    reason:
        'La page du groupe doit contenir au moins un Scrollable.',
  );

  debugPrint(
    '[GROUPES] Nombre de Scrollable sur la page : '
    '${scrollables.evaluate().length}',
  );

  // On conserve le choix du dernier Scrollable utilisé dans le
  // Parcours 1 pour atteindre la section située plus bas dans la page.
  final scrollableFinder = scrollables.last;

  await tester.scrollUntilVisible(
    statusFinder,
    300,
    scrollable: scrollableFinder,
    maxScrolls: 30,
  );

  await tester.pumpAndSettle();

  await _waitFor(
    tester,
    find.text('Ton statut'),
    description: 'Section Ton statut visible',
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

  // La recherche de carte est identique à celle du Parcours 1.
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
        (member) => member['pseudo']?.toString() == pseudo,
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
    reason: 'Statut incorrect pour $pseudo.',
  );

  if (adminStatus != null) {
    expect(
      rows.single['adminStatus'],
      adminStatus,
      reason: 'Statut administrateur incorrect pour $pseudo.',
    );
  }
}

// ============================================================================
// VÉRIFICATION DE L'AUTEUR DE L'ACCEPTATION
// ============================================================================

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
