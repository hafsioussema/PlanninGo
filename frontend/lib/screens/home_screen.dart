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
      body: SafeArea(child: _getPage(_selectedIndex)),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.deepPurple,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups),
            label: 'Groups',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.event),
            label: 'My events',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_turned_in),
            label: 'Demandes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Amis',
          ),
        ],
      ),
    );
  }
} 