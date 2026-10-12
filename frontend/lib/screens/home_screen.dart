import 'package:flutter/material.dart';
import 'user_list_screen.dart';
import 'profile_screen.dart';
import 'home_main_content.dart';
import 'my_events_screen.dart';
import '../services/auth_service.dart';
import '../config.dart';
import 'requests_screen.dart';
import 'conversations_screen.dart';
import 'friendship_screen.dart';
import 'share_demo_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
    
  Map<String, dynamic>? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final user = await AuthService.getUser();
      setState(() {
        _currentUser = user;
      });
    } catch (e) {
      print('Erreur chargement utilisateur: $e');
    }
  }

  Future<String?> getUserId() async {
    final user = await AuthService.getUser();
    return user?['_id']?.toString();
  }

  Widget _getPage(int index) {
    if (index == 2) {
      // Onglet My events : id dynamique
      return FutureBuilder<String?>(
        future: getUserId(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return Center(child: Text('Utilisateur non connecté'));
          }
          return MyEventsScreen(userId: snapshot.data!);
        },
      );
    }
    if (index == 4) {
      return RequestsScreen();
    }
    if (index == 5) {
      return ProfileScreen();
    }
    if (index == 6) {
      return FriendshipScreen();
    }
    // Autres onglets
    switch (index) {
      case 0:
        return HomeMainContent();
      case 1:
        return UserListScreen();
      case 3:
        return ConversationsScreen();
      default:
        return HomeMainContent();
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rawPhoto = _currentUser?['photo']?.toString();
    final currentPhotoUrl = rawPhoto == null || rawPhoto.isEmpty
        ? null
        : rawPhoto.startsWith('http://') || rawPhoto.startsWith('https://')
            ? rawPhoto
            : rawPhoto.startsWith('/')
                ? AppConfig.apiBaseUrl + rawPhoto
                : AppConfig.uploadsUrl + rawPhoto;

    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF123B5C), Color(0xFF0F766E), Color(0xFF0F9D8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.bolt_rounded, color: Color(0xFF0F9D8A), size: 24),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Catalyst',
                              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Discover · Connect · Plan',
                              style: TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: Colors.white.withOpacity(0.20),
                        backgroundImage: currentPhotoUrl == null ? null : NetworkImage(currentPhotoUrl),
                        child: currentPhotoUrl == null
                            ? const Icon(Icons.person_outline_rounded, size: 25, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentUser?['name']?.toString() ?? 'Catalyst member',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _currentUser?['email']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.home),
              title: Text('Home'),
              selected: _selectedIndex == 0,
              onTap: () { setState(() { _selectedIndex = 0; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.explore),
              title: Text('Discover'),
              selected: _selectedIndex == 1,
              onTap: () { setState(() { _selectedIndex = 1; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.event),
              title: Text('My Events'),
              selected: _selectedIndex == 2,
              onTap: () { setState(() { _selectedIndex = 2; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.chat),
              title: Text('Chat'),
              selected: _selectedIndex == 3,
              onTap: () { setState(() { _selectedIndex = 3; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.assignment_turned_in),
              title: Text('Requests'),
              selected: _selectedIndex == 4,
              onTap: () { setState(() { _selectedIndex = 4; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.person),
              title: Text('Profile'),
              selected: _selectedIndex == 5,
              onTap: () { setState(() { _selectedIndex = 5; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.people),
              title: Text('Friends'),
              selected: _selectedIndex == 6,
              onTap: () { setState(() { _selectedIndex = 6; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.share, color: Color(0xFF0F9D8A)),
              title: Text('Event Sharing', style: TextStyle(color: Color(0xFF0F9D8A))),
              selected: _selectedIndex == 7,
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => ShareDemoScreen()),
                );
              },
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: Colors.red),
              title: Text('Logout', style: TextStyle(color: Colors.red)),
              onTap: () async {
                await AuthService.logout();
                if (mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                }
              },
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWideLayout = constraints.maxWidth >= 1100;

            if (isWideLayout) {
              return Row(
                children: [
                  Container(
                    width: 260,
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 24, 16, 20),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF123B5C), Color(0xFF0F9D8A)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 27),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Catalyst',
                                      style: TextStyle(
                                        color: Color(0xFF123B5C),
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Discover • Connect • Plan',
                                      style: TextStyle(color: Color(0xFF64748B), fontSize: 10),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: NavigationRail(
                            extended: true,
                            minExtendedWidth: 248,
                            backgroundColor: Colors.white,
                            selectedIndex: _selectedIndex,
                            onDestinationSelected: _onItemTapped,
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.home_outlined),
                                selectedIcon: Icon(Icons.home_rounded),
                                label: Text('Home'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.explore_outlined),
                                selectedIcon: Icon(Icons.explore_rounded),
                                label: Text('Discover'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.event_outlined),
                                selectedIcon: Icon(Icons.event_rounded),
                                label: Text('My Events'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.chat_bubble_outline_rounded),
                                selectedIcon: Icon(Icons.chat_bubble_rounded),
                                label: Text('Messages'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.assignment_outlined),
                                selectedIcon: Icon(Icons.assignment_rounded),
                                label: Text('Requests'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.person_outline_rounded),
                                selectedIcon: Icon(Icons.person_rounded),
                                label: Text('Profile'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.people_outline_rounded),
                                selectedIcon: Icon(Icons.people_rounded),
                                label: Text('Friends'),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => ShareDemoScreen()),
                              );
                            },
                            icon: const Icon(Icons.ios_share_rounded, size: 18),
                            label: const Text('Share an event'),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: TextButton.icon(
                            onPressed: () async {
                              await AuthService.logout();
                              if (!mounted) return;
                              Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                            },
                            icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
                            label: const Text('Sign out', style: TextStyle(color: Color(0xFFDC2626))),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: _getPage(_selectedIndex)),
                ],
              );
            }

            return Stack(
              children: [
                _getPage(_selectedIndex),
                Positioned(
                  right: 20,
                  bottom: 20,
                  child: FloatingActionButton.small(
                    heroTag: 'catalyst-mobile-menu',
                    tooltip: 'Open menu',
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                    child: const Icon(Icons.menu_rounded),
                  ),
                ),
              ],
            );
          },
        ),
      )
    );
  }
} 