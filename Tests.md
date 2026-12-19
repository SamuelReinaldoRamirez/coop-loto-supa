Les scripts SQL
Restauration générale — reset_test_suite.sql
Ce script restaure l’état de référence des données utilisées par la suite.

Il lit Groups pour retrouver groupTest.
Lors du premier lancement, il crée le schéma test_support et y sauvegarde des instantanés :
les lignes Members des comptes de test ;
les lignes Group_grids de groupTest ;
les crédits des comptes de test ;
éventuellement la ligne userInexistantTest.
Aux lancements suivants, il restaure ces instantanés dans Members, Group_grids et Users. Il supprime aussi userInexistantTest puis restaure son état sauvegardé.
Il supprime les sauvegardes temporaires des parcours 1 à 6, notamment après une
exécution interrompue.
Le premier lancement capture donc l’état de référence présent à ce moment-là. Les restaurations suivantes reviennent à cet état.
Il crée si nécessaire les comptes de test manquants adminGlobalTest et membreTest, avec le mot de passe de userTest, puis rétablit leurs rôles et adhésions de référence à groupTest. Cela permet aux parcours 4 à 6 d'être lancés seuls après un reset.

Parcours 1 — prepare_parcours_1_test.sql
Vérifie que userTest, adminGlobalExterneTest et groupTest existent.
Sauvegarde dans des tables temporaires les lignes Members qui seront touchées,
ainsi que l'éventuel compte userInexistantTest.
Supprime de Members toutes les adhésions et demandes de userTest, quel que soit le groupe.
Supprime de Members l’éventuelle adhésion d’adminGlobalExterneTest à groupTest.
Supprime les lignes Members de userInexistantTest, puis ce compte de Users.
Vérifie que ces conditions sont bien obtenues.
Il prépare ainsi un utilisateur sans adhésion, un super-admin extérieur au groupe et un identifiant de connexion inexistant.
post_parcours_1_test.sql restaure les adhésions et l'éventuel compte supprimé.

Parcours 2 — prepare_parcours_2_test.sql
Ce script vérifie l’état, sans modifier les adhésions métier.

Vérifie dans Users que les quatre comptes existent et ont les rôles attendus.
Vérifie dans Members que userTest n’a pas déjà de demande, qu’adminGlobalExterneTest n’est pas membre de groupTest, qu’adminGlobalMembreTest est membre simple et qu’adminGroupeTest est administrateur du groupe.
Crée une table temporaire public."Parcours2_Members_Backup" contenant leurs adhésions à groupTest.
La sauvegarde sert à restaurer les données. `post_parcours_2_test.sql` restaure
les adhésions à l'état antérieur au test et supprime la sauvegarde.

Parcours 3 — prepare_parcours_3_test.sql
Peut être exécuté après le parcours 2 ou seul après un reset. Il sauvegarde l’adhésion de userTest dans public."Parcours3_Members_Backup" si elle existe, puis la retire de Members. Il crée ensuite userTestCooldownExpired avec le même mot de passe que userTest et ajoute pour lui une ligne Members rejected dont created_at et updated_at datent de 25 heures.
post_parcours_3_test.sql supprime cette ligne et ce compte temporaire, puis restaure l’adhésion initiale de userTest. reset_test_suite.sql nettoie également le compte temporaire si le parcours est interrompu.

Parcours 4 — prepare_parcours_4_test.sql
Sauvegarde d'abord les adhésions avant toute modification. Vérifie ensuite dans
Users les comptes et leurs rôles. Si userTest n'a pas d'adhésion acceptée à
groupTest, le script lui en prépare une pour permettre un lancement indépendant.
Vérifie dans Members l’état initial attendu : administrateur global, administrateur du groupe, membre simple et userTest membre simple.
Après le test, post_parcours_4_test.sql restaure les adhésions sauvegardées, vérifie le résultat, puis supprime cette table temporaire.

Parcours 5 — prepare_parcours_5_test.sql
Vérifie dans Groups, Users et Members que groupTest existe et que membreTest en est membre simple accepté.
Sauvegarde les lignes Group_grids de groupTest et le solde de crédits de membreTest.
post_parcours_5_test.sql restaure ces grilles et ce solde après le test.

Parcours 6 — prepare_parcours_6_test.sql
Vérifie dans Groups, Users et Members que le groupe, l’administrateur global et le membre accepté sont présents.
Sauvegarde Draws. Le test reste en lecture seule et ne lance pas de collecte réelle.
post_parcours_6_test.sql vérifie que les tirages sont inchangés puis supprime la sauvegarde.

Ce que vérifie chaque test Flutter
Le lanceur global restaure l'état de référence au démarrage. Pour chaque parcours,
il exécute obligatoirement, dans cet ordre, le SQL de préparation, le fichier Dart
et le SQL post-test. Chaque lanceur individuel utilise exactement la même séquence
après une restauration initiale. Les scripts post-test restaurent les données
sauvegardées par la préparation, même si le test Flutter échoue. En cas d'échec
de restauration, le lanceur tente aussi le reset général.

parcours_1.dart — connexion et navigation
Il vérifie notamment :

qu’un pseudo inexistant et un mauvais mot de passe sont refusés, sans créer de session ;
que userTest peut se connecter, que son profil et ses crédits s’affichent ;
que la session est conservée après le remontage de l’application ;
que la page d’achat de crédits est accessible, sans effectuer de paiement ;
que userTest, sans adhésion, voit le bon état dans « Mes groupes » et peut consulter la fiche publique de groupTest ;
qu’adminGlobalExterneTest, bien qu’il soit super-admin, reste extérieur au groupe et ne voit pas les commandes de gestion des demandes ;
que la déconnexion supprime bien les informations de session.
Le test consulte surtout Users, Groups et Members. Les tentatives de connexion invalides ne doivent créer ni session ni adhésion.

parcours_2.dart — demandes d’adhésion et permissions
C’est le parcours qui fait évoluer l’adhésion de userTest dans Members.

userTest envoie une demande et le test vérifie qu’une seule ligne pending est enregistrée.
Il vérifie qu’une seconde demande ne crée pas de doublon et ne change pas le statut.
Il vérifie qu’un super-admin non membre ne peut pas consulter ou traiter les demandes dans cette interface.
Il vérifie qu’un membre simple peut voir la demande, mais ne peut pas l’accepter ou la refuser.
Il se connecte comme administrateur du groupe, accepte la demande et vérifie via l’API que le statut passe de pending à accepted. Le modèle actuel ne conserve pas de champ identifiant l’auteur de l’acceptation.
Il vérifie que userTest apparaît ensuite dans « Mes groupes » et possède une seule adhésion acceptée.
Le résultat final — userTest accepté dans groupTest — sert de précondition au parcours 3.

parcours_3.dart — refus récent et refus expiré
`prepare_parcours_3_test.sql` sauvegarde l’état de `userTest`, retire son adhésion acceptée si le parcours 2 vient de la créer, puis crée `userTestCooldownExpired`. Ce compte temporaire reprend le mot de passe de `userTest` et reçoit une ligne `Members` au statut rejected dont `updated_at` date de plus de 24 heures.

Le test fait déposer puis refuser une demande de `userTest`. Après reconnexion, il vérifie que l’interface affiche le délai de 24 heures et que l’API refuse une nouvelle demande sans créer de doublon. Il se connecte ensuite avec `userTestCooldownExpired` et vérifie que sa demande ancienne peut redevenir pending en réutilisant la même ligne `Members`. Il vérifie aussi qu’`adminGlobalMembreTest` et `adminGroupeTest`, déjà membres, ne peuvent pas redemander à rejoindre le groupe.

`post_parcours_3_test.sql` supprime le compte temporaire et sa ligne `Members`, puis restaure l’état sauvegardé de `userTest`. `reset_test_suite.sql` supprime également le compte temporaire si le parcours est interrompu.

parcours_4.dart — rôles et demandes de promotion
Le test vérifie les permissions des différents rôles :

le super-admin global est reconnu comme tel ;
un membre simple ne peut pas promouvoir quelqu’un, mais peut déposer une demande pour devenir administrateur ;
l’administrateur du groupe peut refuser cette demande ;
userTest peut quitter le groupe ;
l’administrateur du groupe peut promouvoir le membre simple ;
le membre promu peut ensuite quitter le groupe.
Ces actions modifient les adhésions et statuts dans Members. La restauration SQL du parcours 4 remet ensuite les quatre comptes dans leur état initial.

parcours_5.dart — création et affichage de grilles
Le test se connecte comme membreTest, ouvre la simulation et vérifie :

qu’une sélection incomplète (pas cinq numéros, puis pas deux étoiles) n’est pas enregistrée ;
qu’une grille valide, avec cinq numéros et deux étoiles, est ajoutée au groupe ;
que les valeurs enregistrées et leur auteur sont corrects ;
le comportement face à une grille identique — refus, fusion ou autorisation selon le résultat de l’API ;
l’affichage des grilles du groupe et certaines commandes de simulation, dont les bornes du curseur.
L’ajout passe par l’API et crée une ligne dans Group_grids. Le test lit aussi Users pour vérifier le solde de crédits, mais ne prétend pas vérifier un tarif précis. Le reset général remet les lignes Group_grids de groupTest et les crédits sauvegardés à leur état de référence.

parcours_6.dart — tirages, statistiques et historiques
Le test vérifie que :

les tirages retournés ont des identifiants uniques, une date et les cinq numéros ainsi que les deux étoiles ;
un super-admin voit l’accès à la collecte, aux statistiques et aux pages de tirages ;
consulter les statistiques et les pages ne modifie pas la liste des tirages ;
un membre simple ne voit pas l’action de collecte, mais peut consulter ses statistiques ;
l’historique du groupe reprend les tirages réels et que les pages de simulation trouvent l’historique attendu.
Il lit les tirages et les adhésions, mais ne lance pas de collecte réelle et ne supprime ni ne modifie de tirage.