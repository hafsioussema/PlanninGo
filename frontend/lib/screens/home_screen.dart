import 'package:flutter/material.dart';
import 'user_list_screen.dart';
import 'profile_screen.dart';
import 'home_main_content.dart';
import 'my_events_screen.dart';
import '../services/auth_service.dart';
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
  Offset _menuButtonPosition = Offset(20, 20); // Position initiale du bouton menu
  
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
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFFB993FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        backgroundImage: _currentUser?['photo'] != null 
                            ? NetworkImage(_currentUser!['photo']) 
                            : null,
                        child: _currentUser?['photo'] == null 
                            ? Icon(Icons.person, size: 28, color: Colors.white) 
                            : null,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentUser?['name'] ?? 'User',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 2),
                            Text(
                              _currentUser?['email'] ?? '',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text('Main Menu', style: TextStyle(color: Colors.white70, fontSize: 14)),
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
              leading: Icon(Icons.share, color: Color(0xFF6C63FF)),
              title: Text('Event Sharing', style: TextStyle(color: Color(0xFF6C63FF))),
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
        child: Stack(
          children: [
            _getPage(_selectedIndex),
            // Menu button draggable avec position personnalisable
            Positioned(
              top: _menuButtonPosition.dy,
              left: _menuButtonPosition.dx,
              child: Draggable(
                feedback: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF6C63FF).withOpacity(0.7),
                        Color(0xFFB993FF).withOpacity(0.6),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF6C63FF).withOpacity(0.4),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(
                      Icons.menu_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                childWhenDragging: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF6C63FF).withOpacity(0.3),
                        Color(0xFFB993FF).withOpacity(0.2),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(
                      Icons.menu_rounded,
                      color: Colors.white.withOpacity(0.5),
                      size: 22,
                    ),
                  ),
                ),
                onDragEnd: (details) {
                  setState(() {
                    // Contraindre la position dans les limites de l'écran
                    final screenSize = MediaQuery.of(context).size;
                    final buttonSize = 50.0; // Taille approximative du bouton
                    
                    double newX = details.offset.dx;
                    double newY = details.offset.dy;
                    
                    // Limites horizontales
                    if (newX < 0) newX = 0;
                    if (newX > screenSize.width - buttonSize) newX = screenSize.width - buttonSize;
                    
                    // Limites verticales (en tenant compte de la SafeArea)
                    if (newY < 0) newY = 0;
                    if (newY > screenSize.height - buttonSize - 100) newY = screenSize.height - buttonSize - 100;
                    
                    _menuButtonPosition = Offset(newX, newY);
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF6C63FF).withOpacity(0.9),
                        Color(0xFFB993FF).withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF6C63FF).withOpacity(0.3),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      onLongPress: () {
                        // Feedback haptique pour indiquer que le bouton peut être déplacé
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Long press and drag to move the menu button'),
                            duration: Duration(seconds: 2),
                            backgroundColor: Color(0xFF6C63FF),
                          ),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Icon(
                          Icons.menu_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 