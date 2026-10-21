import 'package:flutter/material.dart';

import '../services/api_service.dart';

class PendingJoinRequestsSection extends StatefulWidget {
  final int groupId;

  const PendingJoinRequestsSection({
    super.key,
    required this.groupId,
  });

  @override
  State<PendingJoinRequestsSection> createState() =>
      _PendingJoinRequestsSectionState();
}

class _PendingJoinRequestsSectionState
    extends State<PendingJoinRequestsSection> {
  final ApiService _api = ApiService();

  bool _loading = true;
  bool _canManageRequests = false;
  bool _permissionsChecked = false;

  String? _error;
  List<Map<String, dynamic>> _requests = [];

  // Identifiants des demandes en cours de traitement.
  final Set<int> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  @override
  void didUpdateWidget(
    covariant PendingJoinRequestsSection oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.groupId != widget.groupId) {
      _loadRequests();
    }
  }

  /// Vérifie les droits à partir des données du backend.
  ///
  /// Les boutons sont activés uniquement si l'utilisateur
  /// est superadministrateur ou administrateur accepté du groupe.
  Future<bool> _checkPermissions(
    List<Map<String, dynamic>> members,
  ) async {
    try {
      final me = await _api.fetchMe();

      final dynamic rawUserId = me['id'] ?? me['user_id'];
      final int? currentUserId =
          int.tryParse(rawUserId?.toString() ?? '');

      final dynamic rawSuperAdmin =
          me['isSuperAdmin'] ?? me['is_super_admin'];

      final bool isSuperAdmin =
          rawSuperAdmin == true ||
          rawSuperAdmin == 1 ||
          rawSuperAdmin?.toString().toLowerCase() == 'true' ||
          rawSuperAdmin?.toString() == '1';

      if (isSuperAdmin) {
        debugPrint(
          '[PendingJoinRequestsSection] '
          'Utilisateur superadministrateur.',
        );
        return true;
      }

      if (currentUserId == null) {
        debugPrint(
          '[PendingJoinRequestsSection] '
          'Identifiant utilisateur introuvable.',
        );
        return false;
      }

      final isGroupAdmin = members.any((member) {
        final dynamic rawMemberUserId =
            member['user_id'] ?? member['user'];

        final int? memberUserId =
            int.tryParse(rawMemberUserId?.toString() ?? '');

        final requestStatus =
            member['request_status']?.toString().toLowerCase();

        final adminStatus =
            member['adminStatus']?.toString().toLowerCase();

        return memberUserId == currentUserId &&
            requestStatus == 'accepted' &&
            adminStatus == 'accepted';
      });

      debugPrint(
        '[PendingJoinRequestsSection] '
        'userId=$currentUserId, '
        'isSuperAdmin=$isSuperAdmin, '
        'isGroupAdmin=$isGroupAdmin',
      );

      return isGroupAdmin;
    } catch (e, stackTrace) {
      // En cas de doute, ne jamais activer les boutons.
      debugPrint(
        '[PendingJoinRequestsSection] '
        'Impossible de vérifier les permissions : $e',
      );
      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  Future<void> _loadRequests() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
      _canManageRequests = false;
      _permissionsChecked = false;
    });

    try {
      final allMembers =
          await _api.fetchGroupMembers(widget.groupId);

      final members = allMembers
          .whereType<Map>()
          .map((member) => Map<String, dynamic>.from(member))
          .toList();

      // Vérifier les permissions indépendamment du chargement
      // des demandes : si cette vérification échoue, les demandes
      // restent visibles, mais les boutons restent désactivés.
      final canManage = await _checkPermissions(members);

      final requests = members
          .where(
            (member) =>
                member['request_status']
                    ?.toString()
                    .toLowerCase() ==
                'pending',
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _requests = requests;
        _canManageRequests = canManage;
        _permissionsChecked = true;
        _loading = false;
      });
    } catch (e, stackTrace) {
      debugPrint(
        '[PendingJoinRequestsSection] '
        'Erreur de chargement : $e',
      );
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _error =
            'Impossible de charger les demandes en attente.';
        _requests = [];
        _canManageRequests = false;
        _permissionsChecked = false;
        _loading = false;
      });
    }
  }

  Future<void> _handleRequest({
    required Map<String, dynamic> request,
    required bool accept,
  }) async {
    // Double vérification côté interface avant l'appel API.
    if (!_permissionsChecked || !_canManageRequests) {
      _showMessage(
        'Seuls les administrateurs du groupe et les '
        'superadministrateurs peuvent traiter les demandes.',
        isError: true,
      );
      return;
    }

    final rawId = request['member_id'] ?? request['id'];
    final memberId = int.tryParse(rawId?.toString() ?? '');

    if (memberId == null) {
      _showMessage(
        'Impossible d’identifier cette demande.',
        isError: true,
      );
      return;
    }

    if (_processingIds.contains(memberId)) return;

    setState(() {
      _processingIds.add(memberId);
    });

    try {
      if (accept) {
        await _api.acceptJoinRequest(
          memberId: memberId,
        );
      } else {
        await _api.rejectJoinRequest(
          memberId: memberId,
        );
      }

      if (!mounted) return;

      _showMessage(
        accept ? 'Demande acceptée.' : 'Demande refusée.',
      );

      await _loadRequests();
    } catch (e, stackTrace) {
      debugPrint(
        '[PendingJoinRequestsSection] '
        'Erreur lors du traitement de la demande '
        '$memberId : $e',
      );
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingIds.remove(memberId);
        });
      }
    }
  }

  String _cleanErrorMessage(Object error) {
    return error
        .toString()
        .replaceFirst(RegExp(r'^Exception:\s*'), '');
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text(_error!),
          trailing: IconButton(
            tooltip: 'Réessayer',
            onPressed: _loadRequests,
            icon: const Icon(Icons.refresh),
          ),
        ),
      );
    }

    if (_requests.isEmpty) {
      return Card(
        child: ListTile(
          leading: Icon(
            Icons.check_circle_outline,
            color: Colors.grey.shade600,
          ),
          title: const Text('Aucune demande en attente'),
          subtitle: const Text(
            'Les nouvelles demandes apparaîtront ici.',
          ),
          trailing: IconButton(
            tooltip: 'Actualiser',
            onPressed: _loadRequests,
            icon: const Icon(Icons.refresh),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_canManageRequests)
          Card(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Seuls les administrateurs du groupe et '
                      'les superadministrateurs peuvent accepter '
                      'ou refuser les demandes.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        for (final request in _requests)
          _buildRequestCard(context, request),
      ],
    );
  }

  Widget _buildRequestCard(
    BuildContext context,
    Map<String, dynamic> request,
  ) {
    final name =
        request['pseudo']?.toString() ?? 'Utilisateur inconnu';

    final rawId = request['member_id'] ?? request['id'];
    final memberId = int.tryParse(rawId?.toString() ?? '');

    final isProcessing = memberId != null &&
        _processingIds.contains(memberId);

    // Les actions sont désactivées si :
    // - l'utilisateur n'a pas les droits ;
    // - les permissions ne sont pas confirmées ;
    // - l'identifiant est invalide ;
    // - la demande est déjà en cours de traitement.
    final actionsDisabled = !_permissionsChecked ||
        !_canManageRequests ||
        memberId == null ||
        isProcessing;

    final primaryColor =
        Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      primaryColor.withOpacity(0.1),
                  child: Icon(
                    Icons.person_add_alt_1,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Demande d’adhésion en attente',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: actionsDisabled
                        ? null
                        : () => _handleRequest(
                              request: request,
                              accept: false,
                            ),
                    child: const Text('Refuser'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: actionsDisabled
                        ? null
                        : () => _handleRequest(
                              request: request,
                              accept: true,
                            ),
                    child: isProcessing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Accepter'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
