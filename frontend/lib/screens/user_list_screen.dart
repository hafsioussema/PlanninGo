import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import 'package:frontend/screens/add_user_screen.dart';
import 'users_map_screen.dart';
import 'login_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/admin_service.dart';

class UserListScreen extends StatefulWidget {
  @override
  _UserListScreenState createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  late Future<List<dynamic>> users;
  Future<Map<String, dynamic>?>? userProfile;
  String? role;

  @override
  void initState() {
    super.initState();
    _loadRoleAndData();
  }

  Future<void> _loadRoleAndData() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    final user = userData != null ? jsonDecode(userData) : null;
    setState(() {
      role = user?['role'] ?? 'user';
      print('ROLE DEBUG: $role');
      if (role == 'admin') {
    users = UserService.getUsers();
      } else {
        userProfile = AuthService.getCurrentUser();
      }
    });
  }

  void refreshUsers() {
    setState(() {
      users = UserService.getUsers();
    });
  }

  Future<void> _logout() async {
    try {
      await AuthService.logout();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => LoginScreen()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la déconnexion'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.10),
        elevation: 0,
        title: Text(role == 'admin' ? 'Utilisateurs' : 'Groupes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(Icons.account_circle, color: Colors.white),
            onPressed: () {
              Navigator.of(context).pushNamed('/profile');
            },
          ),
          if (role == 'admin')
            IconButton(
              icon: Icon(Icons.admin_panel_settings, color: Colors.white),
              onPressed: () async {
                final result = await showDialog(
                  context: context,
                  builder: (context) => CreateAdminDialog(),
                );
                if (result == true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Administrateur créé avec succès !'), backgroundColor: Colors.deepPurple),
                  );
                  refreshUsers();
                }
              },
            ),
          if (role == 'admin')
            IconButton(
              icon: Icon(Icons.map_outlined, color: Colors.white),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => UsersMapScreen()),
                );
              },
            ),
          if (role == 'admin')
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: refreshUsers,
            ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: _logout,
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
        child: role == null
            ? Center(child: CircularProgressIndicator(color: Colors.deepPurple))
            : role == 'admin'
                ? FutureBuilder<List<dynamic>>(
                    future: users,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                      } else if (snapshot.hasError) {
                        return Center(child: Text('Erreur: \\${snapshot.error}', style: TextStyle(color: Colors.white70)));
                      } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return Center(child: Text('Aucun utilisateur', style: TextStyle(color: Colors.white70)));
                      }
                      final userList = snapshot.data!;
                      return ListView(
                        padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                        children: userList.map<Widget>((user) {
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
                            ),
                          );
                        }).toList(),
                      );
                    },
                  )
                : FutureBuilder<Map<String, dynamic>?> (
                    future: userProfile,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                      } else if (snapshot.hasError) {
                        return Center(child: Text('Erreur: \\${snapshot.error}', style: TextStyle(color: Colors.white70)));
                      } else if (!snapshot.hasData || snapshot.data == null) {
                        return Center(child: Text('Profil non trouvé', style: TextStyle(color: Colors.white70)));
                      }
                      final user = snapshot.data!;
                      return ListView(
                        padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                        children: [
                          Card(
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
                            ),
                          ),
                          if (user['location'] != null)
                            Card(
                              color: Colors.white.withOpacity(0.18),
                              elevation: 6,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              child: ListTile(
                                leading: Icon(Icons.location_on, color: Colors.deepPurple),
                                title: Text('Localisation', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
                                subtitle: Text(user['location'].toString(), style: TextStyle(color: Colors.white70)),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
      ),
      floatingActionButton: role == 'admin'
          ? FloatingActionButton(
              backgroundColor: Colors.deepPurple,
              child: Icon(Icons.add, color: Colors.white),
              onPressed: () async {
                final result = await Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => AddUserScreen()),
                );
                if (result == true) {
                  refreshUsers();
                }
              },
            )
          : null,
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
