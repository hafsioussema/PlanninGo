import 'package:flutter/material.dart';
import 'user_list_screen.dart';
import 'profile_screen.dart';
import 'home_main_content.dart';
import 'my_events_screen.dart';
import '../services/auth_service.dart';
import 'requests_screen.dart';
import 'conversations_screen.dart';
import 'friendship_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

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
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(56),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              'Planningo',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
            iconTheme: IconThemeData(color: Colors.white),
            centerTitle: false,
            automaticallyImplyLeading: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
        ),
      ),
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
                  Icon(Icons.account_circle, size: 48, color: Colors.white),
                  SizedBox(height: 8),
                  Text('Planningo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22)),
                  SizedBox(height: 4),
                  Text('Menu principal', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.home),
              title: Text('Accueil'),
              selected: _selectedIndex == 0,
              onTap: () { setState(() { _selectedIndex = 0; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.groups),
              title: Text('Groupes'),
              selected: _selectedIndex == 1,
              onTap: () { setState(() { _selectedIndex = 1; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.event),
              title: Text('Mes événements'),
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
              title: Text('Demandes'),
              selected: _selectedIndex == 4,
              onTap: () { setState(() { _selectedIndex = 4; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.person),
              title: Text('Profil'),
              selected: _selectedIndex == 5,
              onTap: () { setState(() { _selectedIndex = 5; }); Navigator.pop(context); },
            ),
            ListTile(
              leading: Icon(Icons.people),
              title: Text('Amis'),
              selected: _selectedIndex == 6,
              onTap: () { setState(() { _selectedIndex = 6; }); Navigator.pop(context); },
            ),
          ],
        ),
      ),
      body: SafeArea(child: _getPage(_selectedIndex)),
    );
  }
} 