import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'search_groups_page.dart';

class HomePage extends StatefulWidget {
  final String username;

  const HomePage({
    super.key,
    required this.username,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  final AuthService _auth = AuthService();
  final ApiService _api = ApiService();

  int _credits = 0;
  bool _loadingCredits = true;
  bool _isSuperAdmin = false;

  final List<String> _titles = [
    'Mes groupes',
    'Recherche',
    'Jeux',
    'Statistiques',
    'Inviter',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final user = await _api.fetchMe();

      if (!mounted) return;

      setState(() {
        _credits = (user['credits'] as num?)?.toInt() ?? 0;
        _isSuperAdmin = user['isSuperAdmin'] == true;
        _loadingCredits = false;
      });

      print('[Home] Crédits : $_credits');
      print('[Home] Super admin : $_isSuperAdmin');
    } catch (e) {
      print('[Home] Erreur lors du chargement des informations : $e');

      if (!mounted) return;

      setState(() {
        _loadingCredits = false;
        _isSuperAdmin = false;
      });
    }
  }

  Future<void> _logout() async {
    print('[Home] Déconnexion...');

    await _auth.clear();

    if (!mounted) return;

    print('[Home] Token supprimé');
    print('[Home] Retour vers Login');

    context.go('/');
  }

  void _buyCredits() {
    context.push('/buy-credits');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RichText(
          text: TextSpan(
            style: Theme.of(context).appBarTheme.titleTextStyle ??
                Theme.of(context).textTheme.titleLarge,
            children: [
              const TextSpan(
                text: 'Coop Loto ',
              ),
              TextSpan(
                text: widget.username,
                style: TextStyle(
                  color: _isSuperAdmin ? Colors.orange : null,
                  fontWeight:
                      _isSuperAdmin ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        centerTitle: true,
        actions: [
          // =========================
          // CRÉDITS
          // =========================

          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _buyCredits,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.credit_card,
                      size: 20,
                    ),
                    const SizedBox(width: 5),
                    _loadingCredits
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            '$_credits',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.add_circle_outline,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // =========================
          // PARAMÈTRES
          // =========================

          PopupMenuButton<String>(
            icon: const Icon(Icons.settings),
            onSelected: (value) async {
              if (value == 'logout') {
                await _logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'logout',
                child: Text('Se déconnecter'),
              ),
            ],
          ),
        ],
      ),

      body: Center(
        child: _currentIndex == 1
            ? SearchGroupsPage(
                username: widget.username,
              )
            : Text(
                _titles[_currentIndex],
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 0) {
            context.go(
              '/groups',
              extra: widget.username,
            );
            return;
          }

          if (index == 2) {
            context.push('/games');
            return;
          }

          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.group),
            label: 'Groupes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'Recherche',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_esports),
            label: 'Jeux',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_add),
            label: 'Inviter',
          ),
        ],
      ),
    );
  }
}