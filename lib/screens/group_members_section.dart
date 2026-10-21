
import 'package:flutter/material.dart';

import '../services/api_service.dart';

class GroupMembersSection extends StatefulWidget {
  final int groupId;
  final String username;

  const GroupMembersSection({
    super.key,
    required this.groupId,
    this.username = '',
  });

  @override
  State<GroupMembersSection> createState() =>
      _GroupMembersSectionState();
}

class _GroupMembersSectionState extends State<GroupMembersSection>
    with AutomaticKeepAliveClientMixin<GroupMembersSection> {
  final ApiService _api = ApiService();

  bool _loading = true;
  bool _actionInProgress = false;

  String? _error;

  List<Map<String, dynamic>> _members = [];

  int? _currentUserId;
  bool _isSuperAdmin = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void didUpdateWidget(covariant GroupMembersSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.groupId != widget.groupId ||
        oldWidget.username != widget.username) {
      _loadMembers();
    }
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  String _adminStatus(Map<String, dynamic> member) {
    return member['adminStatus']?.toString().toLowerCase() ?? '';
  }

  bool _isAdmin(Map<String, dynamic> member) {
    return _adminStatus(member) == 'accepted';
  }

  bool _isCurrentUser(Map<String, dynamic> member) {
    final memberUserId = _toInt(member['user_id']);

    if (_currentUserId != null && memberUserId != null) {
      return memberUserId == _currentUserId;
    }

    final pseudo = member['pseudo']?.toString() ?? '';

    return widget.username.isNotEmpty &&
        pseudo == widget.username;
  }

  bool get _currentUserIsGroupAdmin {
    return _members.any(
      (member) => _isCurrentUser(member) && _isAdmin(member),
    );
  }

  bool get _canManageAdmins {
    return _isSuperAdmin || _currentUserIsGroupAdmin;
  }

  Future<void> _loadMembers() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      // Le profil permet notamment de connaître le statut superadmin.
      final me = await _api.fetchMe();

      final currentUserId = _toInt(me['id']);
      final isSuperAdmin = me['isSuperAdmin'] == true;

      final allMembers =
          await _api.fetchGroupMembers(widget.groupId);

      final members = allMembers
          .whereType<Map>()
          .map(
            (member) => Map<String, dynamic>.from(member),
          )
          .where(
            (member) =>
                member['request_status']?.toString().toLowerCase() ==
                'accepted',
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _currentUserId = currentUserId;
        _isSuperAdmin = isSuperAdmin;
        _members = members;
        _loading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('[GroupMembersSection] Erreur : $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _error = 'Impossible de charger les membres du groupe.';
        _loading = false;
      });
    }
  }

  Future<void> _runAction({
    required String successMessage,
    required Future<Map<String, dynamic>> Function() action,
  }) async {
    if (_actionInProgress) return;

    setState(() {
      _actionInProgress = true;
    });

    try {
      final result = await action();

      if (!mounted) return;

      final message =
          result['message']?.toString() ?? successMessage;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message)),
        );

      await _loadMembers();
    } catch (e, stackTrace) {
      debugPrint('[GroupMembersSection] Action échouée : $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
            ),
            backgroundColor: Colors.red.shade700,
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _actionInProgress = false;
        });
      }
    }
  }

  Future<void> _requestAdmin() async {
    await _runAction(
      successMessage: 'Demande d’administration envoyée.',
      action: () => _api.requestGroupAdmin(widget.groupId),
    );
  }

  Future<void> _acceptAdminRequest(
    Map<String, dynamic> member,
  ) async {
    final memberId = _toInt(member['member_id']);

    if (memberId == null) {
      _showError('Identifiant du membre introuvable.');
      return;
    }

    await _runAction(
      successMessage: 'Demande d’administration acceptée.',
      action: () => _api.acceptAdminRequest(
        memberId: memberId,
      ),
    );
  }

  Future<void> _rejectAdminRequest(
    Map<String, dynamic> member,
  ) async {
    final memberId = _toInt(member['member_id']);

    if (memberId == null) {
      _showError('Identifiant du membre introuvable.');
      return;
    }

    await _runAction(
      successMessage: 'Demande d’administration refusée.',
      action: () => _api.rejectAdminRequest(
        memberId: memberId,
      ),
    );
  }

  Future<void> _promoteMember(
    Map<String, dynamic> member,
  ) async {
    final memberId = _toInt(member['member_id']);

    if (memberId == null) {
      _showError('Identifiant du membre introuvable.');
      return;
    }

    final name = member['pseudo']?.toString() ?? 'ce membre';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Promouvoir ce membre ?'),
          content: Text(
            '$name deviendra administrateur de ce groupe.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Promouvoir'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _runAction(
      successMessage: '$name est maintenant administrateur.',
      action: () => _api.promoteGroupMember(
        groupId: widget.groupId,
        memberId: memberId,
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(30),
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
            onPressed: _loadMembers,
            icon: const Icon(Icons.refresh),
          ),
        ),
      );
    }

    if (_members.isEmpty) {
      return _buildEmptyState(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_actionInProgress) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
        ],
        for (final member in _members)
          _buildMemberCard(context, member),
      ],
    );
  }

  Widget _buildMemberCard(
    BuildContext context,
    Map<String, dynamic> member,
  ) {
    final name = member['pseudo']?.toString() ?? 'Inconnu';
    final totalSpent = member['total_spent'] ?? 0;

    final isCurrentUser = _isCurrentUser(member);
    final isGroupAdmin = _isAdmin(member);
    final adminStatus = _adminStatus(member);
    final primaryColor = Theme.of(context).colorScheme.primary;

    final hasPendingAdminRequest = adminStatus == 'pending';

    // Le membre courant peut demander à devenir admin si :
    // - il n'est pas déjà admin ;
    // - aucune demande n'est en attente.
    // NULL et rejected permettent tous deux une nouvelle demande.
    final canRequestAdmin = isCurrentUser &&
        !isGroupAdmin &&
        !hasPendingAdminRequest;

    // Un admin de groupe ou un superadmin peut gérer
    // les demandes des autres membres et les promouvoir.
    final canManageThisMember =
        _canManageAdmins && !isCurrentUser;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar.
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      name.isNotEmpty
                          ? name[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                // Pseudo et badges.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 7,
                        runSpacing: 5,
                        crossAxisAlignment:
                            WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (isGroupAdmin) _buildAdminBadge(),
                          if (hasPendingAdminRequest)
                            _buildPendingAdminBadge(),
                        ],
                      ),
                      if (isCurrentUser) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Vous',
                          style: TextStyle(
                            fontSize: 13,
                            color: primaryColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Icon(
                  isCurrentUser
                      ? Icons.person
                      : Icons.person_outline,
                  color: isCurrentUser
                      ? primaryColor
                      : Colors.grey.shade500,
                ),
              ],
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 17,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 6),
                Text(
                  'Apport : $totalSpent',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),

            // Actions personnelles.
            if (canRequestAdmin) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed:
                      _actionInProgress ? null : _requestAdmin,
                  icon: const Icon(Icons.shield_outlined),
                  label: const Text(
                    'Demander à devenir admin',
                  ),
                ),
              ),
            ],

            if (isCurrentUser && hasPendingAdminRequest) ...[
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(
                    Icons.hourglass_top_rounded,
                    size: 17,
                    color: Colors.orange,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Votre demande d’administration est en attente.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            // Actions réservées aux admins de groupe
            // et aux superadmins.
            if (canManageThisMember &&
                hasPendingAdminRequest) ...[
              const SizedBox(height: 12),
              const Text(
                'Demande d’administration',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _actionInProgress
                        ? null
                        : () => _acceptAdminRequest(member),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Accepter'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _actionInProgress
                        ? null
                        : () => _rejectAdminRequest(member),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Refuser'),
                  ),
                ],
              ),
            ],

            if (canManageThisMember &&
                !isGroupAdmin &&
                !hasPendingAdminRequest) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _actionInProgress
                      ? null
                      : () => _promoteMember(member),
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text('Promouvoir admin'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAdminBadge() {
    final badgeColor = Colors.orange.shade800;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.13),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: badgeColor.withOpacity(0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shield_rounded,
            size: 14,
            color: badgeColor,
          ),
          const SizedBox(width: 4),
          Text(
            'Admin',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingAdminBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.amber.shade800.withOpacity(0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.hourglass_top_rounded,
            size: 13,
            color: Colors.amber.shade900,
          ),
          const SizedBox(width: 4),
          Text(
            'Demande admin',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.amber.shade900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.people_outline,
                size: 45,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Aucun membre accepté',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Les membres apparaîtront ici une fois '
              'leur demande acceptée.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}