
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
  String? _error;
  List<Map<String, dynamic>> _members = [];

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

    if (oldWidget.groupId != widget.groupId) {
      _loadMembers();
    }
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final allMembers =
          await _api.fetchGroupMembers(widget.groupId);

      final members = allMembers
          .whereType<Map>()
          .where(
            (member) =>
                member['request_status']?.toString().toLowerCase() ==
                'accepted',
          )
          .map(
            (member) => Map<String, dynamic>.from(member),
          )
          .toList();

      if (!mounted) return;

      setState(() {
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
      children: [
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

    final isCurrentUser =
        widget.username.isNotEmpty && name == widget.username;

    // Statut d'administrateur de CE groupe.
    final isGroupAdmin = member['isGroupAdmin'] == true;

    final primaryColor = Theme.of(context).colorScheme.primary;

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
        child: Row(
          children: [
            // Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 14),

            // Pseudo, insigne admin et indication "Vous".
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      if (isGroupAdmin)
                        _buildAdminBadge(),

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

            // Apport
            Text(
              'Apport : $totalSpent',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),

            const SizedBox(width: 12),

            // Icône du membre
            Icon(
              isCurrentUser ? Icons.person : Icons.person_outline,
              color: isCurrentUser ? primaryColor : Colors.grey.shade500,
            ),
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
              'Les membres apparaîtront ici une fois leur demande acceptée.',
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


// import 'package:flutter/material.dart';

// import '../services/api_service.dart';

// class GroupMembersSection extends StatefulWidget {
//   final int groupId;
//   final String username;

//   const GroupMembersSection({
//     super.key,
//     required this.groupId,
//     this.username = '',
//   });

//   @override
//   State<GroupMembersSection> createState() =>
//       _GroupMembersSectionState();
// }

// class _GroupMembersSectionState extends State<GroupMembersSection>
//     with AutomaticKeepAliveClientMixin<GroupMembersSection> {
//   final ApiService _api = ApiService();

//   bool _loading = true;
//   String? _error;
//   List<Map<String, dynamic>> _members = [];

//   @override
//   bool get wantKeepAlive => true;

//   @override
//   void initState() {
//     super.initState();
//     _loadMembers();
//   }

//   @override
//   void didUpdateWidget(covariant GroupMembersSection oldWidget) {
//     super.didUpdateWidget(oldWidget);

//     if (oldWidget.groupId != widget.groupId) {
//       _loadMembers();
//     }
//   }

//   Future<void> _loadMembers() async {
//     setState(() {
//       _loading = true;
//       _error = null;
//     });

//     try {
//       final allMembers =
//           await _api.fetchGroupMembers(widget.groupId);

//       final members = allMembers
//           .whereType<Map>()
//           .where(
//             (member) =>
//                 member['request_status']?.toString().toLowerCase() ==
//                 'accepted',
//           )
//           .map(
//             (member) => Map<String, dynamic>.from(member),
//           )
//           .toList();

//       if (!mounted) return;

//       setState(() {
//         _members = members;
//         _loading = false;
//       });
//     } catch (e, stackTrace) {
//       debugPrint('[GroupMembersSection] Erreur : $e');
//       debugPrintStack(stackTrace: stackTrace);

//       if (!mounted) return;

//       setState(() {
//         _error = 'Impossible de charger les membres du groupe.';
//         _loading = false;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     super.build(context);

//     if (_loading) {
//       return const Padding(
//         padding: EdgeInsets.all(30),
//         child: Center(
//           child: CircularProgressIndicator(),
//         ),
//       );
//     }

//     if (_error != null) {
//       return Card(
//         child: ListTile(
//           leading: const Icon(Icons.error_outline),
//           title: Text(_error!),
//           trailing: IconButton(
//             tooltip: 'Réessayer',
//             onPressed: _loadMembers,
//             icon: const Icon(Icons.refresh),
//           ),
//         ),
//       );
//     }

//     if (_members.isEmpty) {
//       return _buildEmptyState(context);
//     }

//     return Column(
//       children: [
//         for (final member in _members)
//           _buildMemberCard(context, member),
//       ],
//     );
//   }

//   Widget _buildMemberCard(
//     BuildContext context,
//     Map<String, dynamic> member,
//   ) {
//     final name = member['pseudo']?.toString() ?? 'Inconnu';
//     final totalSpent = member['total_spent'] ?? 0;
//     final isCurrentUser =
//         widget.username.isNotEmpty && name == widget.username;

//     final primaryColor = Theme.of(context).colorScheme.primary;

//     return Card(
//       margin: const EdgeInsets.only(bottom: 12),
//       elevation: 2,
//       shadowColor: Colors.black.withOpacity(0.1),
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(
//           horizontal: 16,
//           vertical: 14,
//         ),
//         child: Row(
//           children: [
//             // Avatar
//             Container(
//               width: 48,
//               height: 48,
//               decoration: BoxDecoration(
//                 color: primaryColor.withOpacity(0.1),
//                 shape: BoxShape.circle,
//               ),
//               child: Center(
//                 child: Text(
//                   name.isNotEmpty ? name[0].toUpperCase() : '?',
//                   style: TextStyle(
//                     fontSize: 19,
//                     fontWeight: FontWeight.bold,
//                     color: primaryColor,
//                   ),
//                 ),
//               ),
//             ),

//             const SizedBox(width: 14),

//             // Nom et statut
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     name,
//                     style: const TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                   if (isCurrentUser) ...[
//                     const SizedBox(height: 3),
//                     Text(
//                       'Vous',
//                       style: TextStyle(
//                         fontSize: 13,
//                         color: primaryColor,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   ],
//                 ],
//               ),
//             ),

//             const SizedBox(width: 8),

//             // Apport
//             Text(
//               'Apport : $totalSpent',
//               style: TextStyle(
//                 fontSize: 13,
//                 color: Colors.grey.shade600,
//               ),
//             ),

//             const SizedBox(width: 12),

//             // Icône du membre
//             Icon(
//               isCurrentUser ? Icons.person : Icons.person_outline,
//               color: isCurrentUser ? primaryColor : Colors.grey.shade500,
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildEmptyState(BuildContext context) {
//     final primaryColor = Theme.of(context).colorScheme.primary;

//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(32),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Container(
//               width: 90,
//               height: 90,
//               decoration: BoxDecoration(
//                 color: primaryColor.withOpacity(0.1),
//                 shape: BoxShape.circle,
//               ),
//               child: Icon(
//                 Icons.people_outline,
//                 size: 45,
//                 color: primaryColor,
//               ),
//             ),
//             const SizedBox(height: 20),
//             const Text(
//               'Aucun membre accepté',
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 fontSize: 21,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Les membres apparaîtront ici une fois leur demande acceptée.',
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 fontSize: 15,
//                 color: Colors.grey.shade600,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
