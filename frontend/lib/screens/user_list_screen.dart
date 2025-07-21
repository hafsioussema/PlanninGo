import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import 'package:frontend/screens/add_user_screen.dart';
import 'users_map_screen.dart';
import 'login_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/admin_service.dart';
import '../services/friendship_service.dart';

class UserListScreen extends StatefulWidget {
  @override
  _UserListScreenState createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  late Future<List<dynamic>> users;
  late Future<List<dynamic>> suggestions;
  String? role;
  String searchQuery = '';
  List<dynamic> searchResults = [];
  bool searching = false;
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    users = UserService.getUsers();
    suggestions = _fetchSuggestions();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    final user = userData != null ? jsonDecode(userData) : null;
    setState(() {
      role = user?['role'] ?? 'user';
    });
  }

  Future<List<dynamic>> _fetchSuggestions() async {
    try {
      final token = await AuthService.getToken();
      return await UserService.getSuggestions(token);
    } catch (e) {
      return [];
    }
  }

  void refreshUsers() {
    setState(() {
      users = UserService.getUsers();
      suggestions = _fetchSuggestions();
    });
  }

  Future<void> _onSearch(String query) async {
    setState(() {
      searching = true;
      searchQuery = query;
    });
    if (query.trim().isEmpty) {
      setState(() {
        searchResults = [];
        searching = false;
      });
      return;
    }
    try {
      final token = await AuthService.getToken();
      final results = await UserService.searchUsers(query, token);
      setState(() {
        searchResults = results;
        searching = false;
      });
    } catch (e) {
      setState(() {
        searchResults = [];
        searching = false;
      });
    }
  }

  Widget _buildUserTile(dynamic user) {
    return Card(
      color: Colors.white.withOpacity(0.18),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple,
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: Text(user['name'] ?? '', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
        subtitle: Text(user['email'] ?? '', style: TextStyle(color: Colors.white70)),
        trailing: IconButton(
          icon: Icon(Icons.person_add),
          onPressed: () async {
            try {
              await FriendshipService.sendInvitation(user['_id']);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invitation envoyée à \'${user['name']}\''), backgroundColor: Colors.green),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
              );
            }
          },
        ),
      ),
    );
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

  int _commonPrefs(dynamic user, List<dynamic> myPrefs) {
    if (user['preferences'] == null || myPrefs == null) return 0;
    return user['preferences'].where((p) => myPrefs.contains(p)).length;
  }

  Future<List<dynamic>> _getMyPrefs() async {
    final user = await AuthService.getUser();
    return user?['preferences'] ?? [];
  }

  Future<Map<String, dynamic>> _getFriendshipData() async {
    // Récupère amis, invitations envoyées/reçues
    final requests = await FriendshipService.getRequests();
    final friends = await FriendshipService.getFriends();
    return {
      'friends': friends,
      'sent': requests['sent'] ?? [],
      'received': requests['received'] ?? [],
    };
  }

  bool _shouldShowUser(dynamic user, String myId, List<dynamic> friends, List<dynamic> sent, List<dynamic> received) {
    if (user['_id'] == myId) return false;
    final email = (user['email'] ?? '').toString().toLowerCase();
    if (email == 'superadmin@planningo.com') return false;
    final role = (user['role'] ?? '').toString().replaceAll(' ', '').toLowerCase();
    if (role.contains('superadmin')) return false;
    if (friends.any((f) => f['_id'] == user['_id'])) return false;
    if (sent.any((s) => s['to']['_id'] == user['_id'])) return false;
    if (received.any((r) => r['from']['_id'] == user['_id'])) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.10),
        elevation: 0,
        title: Text('Découvrir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: refreshUsers,
          ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await AuthService.logout();
              if (mounted) Navigator.of(context).pushReplacementNamed('/login');
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 8),
              child: TextField(
                controller: searchController,
                onChanged: _onSearch,
                style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: 'Rechercher un utilisateur...',
                  hintStyle: TextStyle(color: Colors.deepPurple.shade200),
                  prefixIcon: Icon(Icons.search, color: Colors.deepPurple),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                ),
              ),
            ),
            if (searching) LinearProgressIndicator(color: Colors.deepPurple),
            if (searchQuery.isNotEmpty)
              Expanded(
                child: searchResults.isEmpty && !searching
                    ? Center(child: Text('Aucun résultat trouvé.', style: TextStyle(color: Colors.white70)))
                    : ListView(
                        children: searchResults.map((user) => _buildUserTile(user)).toList(),
                      ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Suggestions pour vous', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
              ),
              FutureBuilder<List<dynamic>>(
                future: Future.wait([suggestions, _getMyPrefs(), _getFriendshipData(), AuthService.getUser()]),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                  } else if (snapshot.hasError || !snapshot.hasData || snapshot.data![0].isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: Text('Aucune suggestion pour le moment.', style: TextStyle(color: Colors.white70))),
                    );
                  } else {
                    final users = snapshot.data![0];
                    final myPrefs = snapshot.data![1];
                    final friendshipData = snapshot.data![2];
                    final myUser = snapshot.data![3];
                    final myId = myUser['_id'];
                    final friends = friendshipData['friends'];
                    final sent = friendshipData['sent'];
                    final received = friendshipData['received'];
                    return SizedBox(
                      height: 120,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: users.where((user) => _shouldShowUser(user, myId, friends, sent, received)).map<Widget>((user) {
                          String state = 'add';
                          if (friends.any((f) => f['_id'] == user['_id'])) state = 'friend';
                          if (sent.any((s) => s['to']['_id'] == user['_id'])) state = 'sent';
                          if (received.any((r) => r['from']['_id'] == user['_id'])) state = 'received';
                          return Container(
                            width: 320,
                            margin: EdgeInsets.only(right: 12),
                            child: UserCard(
                              user: user,
                              commonPrefs: _commonPrefs(user, myPrefs),
                              state: state,
                              onAdd: () async {
                                try {
                                  await FriendshipService.sendInvitation(user['_id']);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Invitation envoyée à \'${user['name']}\''), backgroundColor: Colors.green),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                                  );
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Tous les utilisateurs', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
              ),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: Future.wait([users, _getMyPrefs(), _getFriendshipData(), AuthService.getUser()]),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                    } else if (snapshot.hasError || !snapshot.hasData || snapshot.data![0].isEmpty) {
                      return Center(child: Text('Aucun utilisateur trouvé.', style: TextStyle(color: Colors.white70)));
                    } else {
                      final usersList = snapshot.data![0];
                      final myPrefs = snapshot.data![1];
                      final friendshipData = snapshot.data![2];
                      final myUser = snapshot.data![3];
                      final myId = myUser['_id'];
                      final friends = friendshipData['friends'];
                      final sent = friendshipData['sent'];
                      final received = friendshipData['received'];
                      return ListView(
                        children: usersList.where((user) => _shouldShowUser(user, myId, friends, sent, received)).map<Widget>((user) {
                          String state = 'add';
                          if (friends.any((f) => f['_id'] == user['_id'])) state = 'friend';
                          if (sent.any((s) => s['to']['_id'] == user['_id'])) state = 'sent';
                          if (received.any((r) => r['from']['_id'] == user['_id'])) state = 'received';
                          return UserCard(
                            user: user,
                            commonPrefs: _commonPrefs(user, myPrefs),
                            state: state,
                            onAdd: () async {
                              try {
                                await FriendshipService.sendInvitation(user['_id']);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Invitation envoyée à \'${user['name']}\''), backgroundColor: Colors.green),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                                );
                              }
                            },
                          );
                        }).toList(),
                      );
                    }
                  },
                ),
              ),
            ]
          ],
        ),
      ),
      floatingActionButton: null,
    );
  }
}

class CreateAdminDialog extends StatefulWidget {
  @override
  _CreateAdminDialogState createState() => _CreateAdminDialogState();
}

class _CreateAdminDialogState extends State<CreateAdminDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Créer un administrateur'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'Nom'),
              validator: (value) => value == null || value.isEmpty ? 'Nom requis' : null,
            ),
            TextFormField(
              controller: _emailController,
              decoration: InputDecoration(labelText: 'Email'),
              validator: (value) => value == null || value.isEmpty ? 'Email requis' : null,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(_error!, style: TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
          child: Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _isLoading
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  try {
                    await AdminService.createAdmin(
                      name: _nameController.text.trim(),
                      email: _emailController.text.trim(),
                    );
                    Navigator.of(context).pop(true);
                  } catch (e) {
                    setState(() {
                      _error = e.toString().replaceAll('Exception: ', '');
                      _isLoading = false;
                    });
                  }
                },
          child: _isLoading ? CircularProgressIndicator(color: Colors.white) : Text('Créer'),
        ),
      ],
    );
  }
}

class UserCard extends StatelessWidget {
  final dynamic user;
  final int commonPrefs;
  final String state; // 'add', 'friend', 'sent', 'received'
  final VoidCallback? onAdd;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  const UserCard({required this.user, required this.commonPrefs, required this.state, this.onAdd, this.onAccept, this.onReject, Key? key}) : super(key: key);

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
            if (state == 'add')
              ElevatedButton.icon(
                icon: Icon(Icons.person_add, size: 18),
                label: Text('Ajouter', style: TextStyle(fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onPressed: onAdd,
              ),
            if (state == 'friend')
              Chip(label: Text('Déjà ami'), backgroundColor: Colors.green.shade100, labelStyle: TextStyle(color: Colors.green.shade800)),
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
