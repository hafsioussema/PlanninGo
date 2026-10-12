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
        final isMobileLayout = MediaQuery.of(context).size.width < 1100;
        return HomeMainContent(
          onOpenMenu: isMobileLayout
              ? () => _scaffoldKey.currentState?.openDrawer()
              : null,
        );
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

  void _onDrawerItemTapped(int index, {required bool closeDrawer}) {
    setState(() => _selectedIndex = index);
    if (closeDrawer) Navigator.of(context).pop();
  }

  Future<void> _signOut() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  void _openShareDemo() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ShareDemoScreen()),
    );
  }

  Widget _drawerSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 7),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.35,
        ),
      ),
    );
  }

  Widget _drawerNavigationItem({
    required int index,
    required String title,
    required IconData icon,
    required bool closeDrawer,
  }) {
    final selected = _selectedIndex == index;
    const accent = Color(0xFF0F9D8A);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: selected ? const Color(0xFFE8F7F4) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _onDrawerItemTapped(index, closeDrawer: closeDrawer),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 21,
                    color: selected ? accent : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: selected ? const Color(0xFF123B5C) : const Color(0xFF334155),
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.circle, size: 8, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationList({required bool inDrawer}) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      children: [
        _drawerSectionLabel('Discover'),
        _drawerNavigationItem(index: 0, title: 'Home', icon: Icons.home_rounded, closeDrawer: inDrawer),
        _drawerNavigationItem(index: 1, title: 'Explore people', icon: Icons.explore_rounded, closeDrawer: inDrawer),
        _drawerSectionLabel('Your plans'),
        _drawerNavigationItem(index: 2, title: 'My events', icon: Icons.event_available_rounded, closeDrawer: inDrawer),
        _drawerSectionLabel('Community'),
        _drawerNavigationItem(index: 6, title: 'Friends', icon: Icons.people_alt_rounded, closeDrawer: inDrawer),
        _drawerNavigationItem(index: 3, title: 'Messages', icon: Icons.chat_bubble_rounded, closeDrawer: inDrawer),
        _drawerSectionLabel('Activity'),
        _drawerNavigationItem(index: 4, title: 'Requests', icon: Icons.inbox_rounded, closeDrawer: inDrawer),
        _drawerSectionLabel('Account'),
        _drawerNavigationItem(index: 5, title: 'Profile', icon: Icons.person_rounded, closeDrawer: inDrawer),
      ],
    );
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
        width: 320,
        backgroundColor: const Color(0xFFF8FAFC),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 14, 8),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF123B5C), Color(0xFF0F9D8A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 26),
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
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.45,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Discover more, together',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close menu',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _onDrawerItemTapped(5, closeDrawer: true),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE8EEF3)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 23,
                            backgroundColor: const Color(0xFFE8F7F4),
                            backgroundImage: currentPhotoUrl == null ? null : NetworkImage(currentPhotoUrl),
                            child: currentPhotoUrl == null
                                ? const Icon(Icons.person_rounded, color: Color(0xFF0F766E), size: 25)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currentUser?['name']?.toString() ?? 'Catalyst member',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF123B5C),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _currentUser?['email']?.toString() ?? 'View your profile',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildNavigationList(inDrawer: true)),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE8EEF3))),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _openShareDemo();
                      },
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Share an event'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _signOut,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Sign out'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        minimumSize: const Size.fromHeight(42),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
                          child: _buildNavigationList(inDrawer: false),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                          child: FilledButton.icon(
                            onPressed: _openShareDemo,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Share an event'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0F766E),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: TextButton.icon(
                            onPressed: _signOut,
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
                if (_selectedIndex != 0)
                  Positioned(
                    left: 14,
                    top: 12,
                    child: Material(
                      color: Colors.white,
                      elevation: 7,
                      shadowColor: const Color(0x22123B5C),
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: IconButton(
                          tooltip: 'Open navigation menu',
                          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Color(0xFF123B5C),
                            size: 24,
                          ),
                        ),
                      ),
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