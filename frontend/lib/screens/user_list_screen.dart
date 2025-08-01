import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import 'package:frontend/screens/add_user_screen.dart';
import 'users_map_screen.dart';
import 'login_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/admin_service.dart';
import '../services/friendship_service.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:ui';
import '../widgets/planningo_app_bar.dart';

class UserListScreen extends StatefulWidget {
  @override
  _UserListScreenState createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  // Helpers pour accès User/Map
  String? getUserId(dynamic user) => user is Map ? user['_id'] : (user is User ? user.id : null);
  String getUserName(dynamic user) => user is Map ? user['name'] : (user is User ? user.name : '');
  String? getUserPhoto(dynamic user) => user is Map ? user['photo'] : null;

  late Future<List<dynamic>> users;
  late Future<List<dynamic>> suggestions;
  String? role;
  String searchQuery = '';
  List<dynamic> searchResults = [];
  bool searching = false;
  TextEditingController searchController = TextEditingController();
  double _distanceKm = 10; // distance par défaut en km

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
      print('🔍 Fetching suggestions...');
      final token = await AuthService.getToken();
      if (token == null) {
        print('❌ No token found');
        return [];
      }
      
      // Essayer d'obtenir la position actuelle
      Position? position;
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        LocationPermission permission = await Geolocator.checkPermission();
        print('📍 Location service enabled: $serviceEnabled, permission: $permission');
        
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          print('📍 Permission after request: $permission');
        }
        
        if (serviceEnabled &&
            (permission == LocationPermission.always || permission == LocationPermission.whileInUse)) {
          position = await Geolocator.getCurrentPosition();
          print('📍 Position obtained: ${position.latitude}, ${position.longitude}');
        }
      } catch (e) {
        print('❌ Location error: $e');
      }
      
      List<dynamic> result;
      if (position != null) {
        // Utilise la distance choisie par l'utilisateur
        print('🌍 Using distance-based suggestions: ${_distanceKm}km');
        result = await UserService.getSuggestionsByDistance(
          token, 
          position.longitude, 
          position.latitude, 
          (_distanceKm * 1000).round()
        );
      } else {
        // fallback classique
        print('🔄 Using fallback suggestions');
        result = await UserService.getSuggestions(token);
      }
      
      print('✅ Suggestions fetched: ${result.length} users');
      return result;
    } catch (e) {
      print('❌ Error fetching suggestions: $e');
      // Essayer le fallback en cas d'erreur
      try {
        final token = await AuthService.getToken();
        if (token != null) {
          final fallbackResult = await UserService.getSuggestions(token);
          print('🔄 Fallback suggestions: ${fallbackResult.length} users');
          return fallbackResult;
        }
      } catch (fallbackError) {
        print('❌ Fallback also failed: $fallbackError');
      }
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

  List<dynamic> getUserPreferences(dynamic user) {
  if (user is Map) return user['preferences'] ?? [];
  return [];
}

int _commonPrefs(dynamic user, List<dynamic> myPrefs) {
  final prefs = getUserPreferences(user);
  if (prefs == null || myPrefs == null) return 0;
  return prefs.where((p) => myPrefs.contains(p)).length;
}

  Future<List<dynamic>> _getMyPrefs() async {
    final user = await AuthService.getUser();
    return user?['preferences'] ?? [];
  }

  Future<Map<String, dynamic>> _getFriendshipData() async {
    // Get friends, sent/received invitations
    final requests = await FriendshipService.getRequests();
    final friends = await FriendshipService.getFriends();
    return {
      'friends': friends,
      'sent': requests['sent'] ?? [],
      'received': requests['received'] ?? [],
    };
  }

  bool _shouldShowUser(dynamic user, String myId, List<dynamic> friends, List<dynamic> sent, List<dynamic> received) {
    final userId = getUserId(user);
if (userId == myId) return false;
final email = user is Map ? (user['email'] ?? '').toString().toLowerCase() : (user is User ? user.email.toLowerCase() : '');
if (email == 'superadmin@planningo.com') return false;
final role = user is Map ? (user['role'] ?? '').toString().replaceAll(' ', '').toLowerCase() : '';
if (role.contains('superadmin')) return false;
if (friends.any((f) => getUserId(f) == userId)) return false;
if (sent.any((s) => getUserId(s['to']) == userId)) return false;
if (received.any((r) => getUserId(r['from']) == userId)) return false;
return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: const PlanningoAppBar(title: 'Discover'),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 80, 16, 8),
                child: TextField(
                controller: searchController,
                onChanged: _onSearch,
                style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: 'Search for a user...',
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
                    ? Center(child: Text('No results found.', style: TextStyle(color: Colors.white70)))
                    : ListView(
                        children: searchResults.map((user) => _buildUserTile(user)).toList(),
                      ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text('Distance:', style: TextStyle(color: Colors.white)),
                    Expanded(
                      child: Slider(
                        value: _distanceKm,
                        min: 1,
                        max: 50,
                        divisions: 49,
                        label: ' ${_distanceKm.round()} km',
                        onChanged: (value) {
                          setState(() {
                            _distanceKm = value;
                            suggestions = _fetchSuggestions();
                          });
                        },
                      ),
                    ),
                    Text('${_distanceKm.round()} km', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Suggestions for you', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
              ),
              FutureBuilder<List<dynamic>>(
                future: Future.wait([suggestions, _getMyPrefs(), _getFriendshipData(), AuthService.getUser()]),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.deepPurple),
                          SizedBox(height: 8),
                          Text('Searching for suggestions...', style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    );
                  } else if (snapshot.hasError) {
                    print('❌ FutureBuilder error: ${snapshot.error}');
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.error, color: Colors.red, size: 32),
                            SizedBox(height: 8),
                            Text('Error loading suggestions', style: TextStyle(color: Colors.white70)),
                            SizedBox(height: 4),
                            Text('${snapshot.error}', style: TextStyle(color: Colors.red, fontSize: 12)),
                            SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  suggestions = _fetchSuggestions();
                                });
                              },
                              child: Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  } else if (!snapshot.hasData) {
                    print('❌ No data in snapshot');
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: Text('No data available.', style: TextStyle(color: Colors.white70))),
                    );
                  } else if (snapshot.data![0].isEmpty) {
                    print('ℹ️ Empty suggestions list');
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.people_outline, color: Colors.white70, size: 32),
                            SizedBox(height: 8),
                            Text('No suggestions for now.', style: TextStyle(color: Colors.white70)),
                            SizedBox(height: 4),
                            Text('Try adjusting the distance or your interests.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ),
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
                    
                    print('📊 Suggestions data:');
                    print('  - Total users: ${users.length}');
                    print('  - My preferences: ${myPrefs.length}');
                    print('  - Friends: ${friends.length}');
                    print('  - Sent invitations: ${sent.length}');
                    print('  - Received invitations: ${received.length}');
                    
                    final filteredUsers = users.where((user) => _shouldShowUser(user, myId, friends, sent, received)).toList();
                    print('  - Filtered users to show: ${filteredUsers.length}');
                    
                    if (filteredUsers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.filter_list_off, color: Colors.white70, size: 32),
                              SizedBox(height: 8),
                              Text('All suggestions are already your friends!', style: TextStyle(color: Colors.white70)),
                              SizedBox(height: 4),
                              Text('Try adjusting the distance to find new users.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    }
                    
                    return SizedBox(
                      height: 160, // increased to avoid overflow
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: filteredUsers.map<Widget>((user) {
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
                                    SnackBar(content: Text('Invitation sent to \'${user['name']}\''), backgroundColor: Colors.green),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                                  );
                                }
                              },
                              distance: user['distance'],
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
                  child: Text('All Users', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
              ),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: Future.wait([users, _getMyPrefs(), _getFriendshipData(), AuthService.getUser()]),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                    } else if (snapshot.hasError || !snapshot.hasData || snapshot.data![0].isEmpty) {
                      return Center(child: Text('No users found.', style: TextStyle(color: Colors.white70)));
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
  final userId = getUserId(user);
  if (friends.any((f) => getUserId(f) == userId)) state = 'friend';
  if (sent.any((s) => getUserId(s['to']) == userId)) state = 'sent';
  if (received.any((r) => getUserId(r['from']) == userId)) state = 'received';
  return UserCard(
    user: user is Map ? user : {
      '_id': userId,
      'name': getUserName(user),
      'photo': getUserPhoto(user),
      // Add other fields if needed for UserCard
    },
    commonPrefs: _commonPrefs(user, myPrefs),
    state: state,
    onAdd: () async {
      try {
        if (userId != null) {
  await FriendshipService.sendInvitation(userId);
}
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invitation sent to \'' + getUserName(user) + '\''), backgroundColor: Colors.green),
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
      title: Text('Create an Administrator'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'Name'),
              validator: (value) => value == null || value.isEmpty ? 'Name required' : null,
            ),
            TextFormField(
              controller: _emailController,
              decoration: InputDecoration(labelText: 'Email'),
              validator: (value) => value == null || value.isEmpty ? 'Email required' : null,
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
          child: Text('Cancel'),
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
          child: _isLoading ? CircularProgressIndicator(color: Colors.white) : Text('Create'),
        ),
      ],
    );
  }
}

class UserCard extends StatelessWidget {
  final dynamic user;
  final int commonPrefs;
  final String state;
  final VoidCallback? onAdd;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final num? distance;
  const UserCard({required this.user, required this.commonPrefs, required this.state, this.onAdd, this.onAccept, this.onReject, this.distance, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      color: Colors.white.withOpacity(0.85), // Opacité augmentée pour plus de contraste
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            height: 80,
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: user['photo'] != null && user['photo'].toString().isNotEmpty
                      ? NetworkImage(user['photo'])
                      : null,
                  child: user['photo'] == null || user['photo'].toString().isEmpty
                      ? Icon(Icons.person, color: Colors.deepPurple, size: 26)
                      : null,
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        user['name'] ?? '',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      SizedBox(
                        width: double.infinity,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (distance != null)
                                Text(
                                  '${(distance! / 1000).toStringAsFixed(1)} km',
                                  style: TextStyle(fontSize: 12, color: Colors.black87),
                                ),
                              if (distance != null && commonPrefs > 0)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                  child: Text('•', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                                ),
                              if (commonPrefs > 0)
                                Text(
                                  '$commonPrefs common interest${commonPrefs > 1 ? 's' : ''}',
                                  style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (state == 'add')
                  IconButton(
                    icon: Icon(Icons.person_add, color: Colors.deepPurple, size: 28),
                    onPressed: onAdd,
                    tooltip: 'Add',
                    splashRadius: 24,
                  ),
                if (state == 'friend')
                  Chip(label: Text('Friend'), backgroundColor: Colors.green.shade50, labelStyle: TextStyle(color: Colors.green.shade800)),
                if (state == 'sent')
                  Chip(label: Text('Invitation sent'), backgroundColor: Colors.orange.shade50, labelStyle: TextStyle(color: Colors.orange.shade800)),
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
        ),
      ),
    );
  }
}
