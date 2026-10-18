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

  Future<void> _loadRequests() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final allMembers =
          await _api.fetchGroupMembers(widget.groupId);

      final requests = allMembers
          .whereType<Map>()
          .where(
            (member) =>
                member['request_status']
                    ?.toString()
                    .toLowerCase() ==
                'pending',
          )
          .map(
            (member) => Map<String, dynamic>.from(member),
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _requests = requests;
        _loading = false;
      });
    } catch (e, stackTrace) {
      debugPrint(
        '[PendingJoinRequestsSection] Erreur de chargement : $e',
      );
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _error =
            'Impossible de charger les demandes en attente.';
        _loading = false;
      });
    }
  }

  Future<void> _handleRequest({
    required Map<String, dynamic> request,
    required bool accept,
  }) async {
    // Le backend renvoie member_id pour identifier la ligne Members.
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
        accept
            ? 'Demande acceptée.'
            : 'Demande refusée.',
      );

      // La demande traitée ne sera plus affichée.
      await _loadRequests();
    } catch (e, stackTrace) {
      debugPrint(
        '[PendingJoinRequestsSection] '
        'Erreur lors du traitement de la demande $memberId : $e',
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
          backgroundColor:
              isError ? Theme.of(context).colorScheme.error : null,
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
      children: [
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

    final primaryColor = Theme.of(context).colorScheme.primary;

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
            // Identité de la personne.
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

            // Actions d'acceptation et de refus.
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isProcessing || memberId == null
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
                    onPressed: isProcessing || memberId == null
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