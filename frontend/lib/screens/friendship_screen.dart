import 'package:flutter/material.dart';
import '../services/friendship_service.dart';
import '../screens/user_profile_screen.dart'; // Added import for UserProfileScreen
import '../widgets/planningo_app_bar.dart';

class FriendshipScreen extends StatefulWidget {
  const FriendshipScreen({Key? key}) : super(key: key);

  @override
  State<FriendshipScreen> createState() => _FriendshipScreenState();
}

class _FriendshipScreenState extends State<FriendshipScreen> {
  List<dynamic> friends = [];
  List<dynamic> received = [];
  List<dynamic> sent = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { loading = true; error = null; });
    try {
      final friendsList = await FriendshipService.getFriends();
      final requests = await FriendshipService.getRequests();
      setState(() {
        friends = friendsList;
        received = requests['received'] ?? [];
        sent = requests['sent'] ?? [];
        loading = false;
      });
    } catch (e) {
      setState(() { error = e.toString(); loading = false; });
    }
  }

  Future<void> _respond(String friendshipId, String action) async {
    try {
      await FriendshipService.respondInvitation(friendshipId, action);
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _buildAvatar(dynamic user) {
    if (user['photo'] != null && user['photo'].toString().isNotEmpty) {
      return CircleAvatar(
        backgroundImage: NetworkImage(user['photo']),
        backgroundColor: Colors.grey[200],
      );
    }
    return CircleAvatar(
      backgroundColor: Colors.deepPurple,
      child: Icon(Icons.person, color: Colors.white),
    );
  }

  int _commonPrefs(dynamic user) {
    return user['preferences'] != null ? user['preferences'].length : 0;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFF8F94FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Scaffold(
          appBar: const PlanningoAppBar(title: 'Amis'),
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              // Header arrondi avec TabBar
              Container(
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade700,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(24, 48, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Amis & Invitations', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                        Icon(Icons.group, color: Colors.white, size: 32),
                      ],
                    ),
                    SizedBox(height: 16),
                    TabBar(
                      indicator: BoxDecoration(
                        color: Colors.deepPurple,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white70,
                      tabs: [
                        Tab(text: 'Mes amis'),
                        Tab(text: 'Reçues'),
                        Tab(text: 'Envoyées'),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // Onglet Mes amis
                    ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: friends.length,
                      itemBuilder: (context, i) => UserCard(
                        user: friends[i],
                        commonPrefs: friends[i]['preferences']?.length ?? 0,
                        state: 'friend',
                      ),
                    ),
                    // Onglet Invitations reçues
                    ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: received.length,
                      itemBuilder: (context, i) => UserCard(
                        user: received[i]['from'],
                        commonPrefs: received[i]['from']['preferences']?.length ?? 0,
                        state: 'received',
                        onAccept: () => _respond(received[i]['_id'], 'accepted'),
                        onReject: () => _respond(received[i]['_id'], 'rejected'),
                      ),
                    ),
                    // Onglet Invitations envoyées
                    ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: sent.length,
                      itemBuilder: (context, i) => UserCard(
                        user: sent[i]['to'],
                        commonPrefs: sent[i]['to']['preferences']?.length ?? 0,
                        state: 'sent',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget UserCard moderne (à placer après la classe _FriendshipScreenState)
class UserCard extends StatelessWidget {
  final dynamic user;
  final int commonPrefs;
  final String state; // 'friend', 'received', 'sent'
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  const UserCard({required this.user, required this.commonPrefs, required this.state, this.onAccept, this.onReject, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withOpacity(0.18),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Row(
          children: [
            user['photo'] != null && user['photo'].toString().isNotEmpty
                ? CircleAvatar(backgroundImage: NetworkImage(user['photo']), radius: 28)
                : CircleAvatar(backgroundColor: Colors.deepPurple, child: Icon(Icons.person, color: Colors.white), radius: 28),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user['name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple, fontSize: 16)),
                  Text(user['email'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  if (commonPrefs > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Wrap(
                        spacing: 4,
                        children: [
                          Chip(
                            label: Text('$commonPrefs centre(s) d\'intérêt commun(s)', style: TextStyle(fontSize: 11)),
                            backgroundColor: Colors.deepPurple.shade50,
                            labelStyle: TextStyle(color: Colors.deepPurple),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (state == 'friend')
              Chip(label: Text('Ami'), backgroundColor: Colors.green.shade100, labelStyle: TextStyle(color: Colors.green.shade800)),
            if (state == 'sent')
              Chip(label: Text('Invitation envoyée'), backgroundColor: Colors.orange.shade100, labelStyle: TextStyle(color: Colors.orange.shade800)),
            if (state == 'received')
              Row(
                children: [
                  IconButton(icon: Icon(Icons.check, color: Colors.green), onPressed: onAccept),
                  IconButton(icon: Icon(Icons.close, color: Colors.red), onPressed: onReject),
                ],
              ),
          ],
        ),
      ),
    );
  }
} 