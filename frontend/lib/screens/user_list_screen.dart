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
      appBar: AppBar(
        title: Text(role == 'admin' ? 'Utilisateurs' : 'Mon profil'),
        actions: [
          if (role == 'admin')
            IconButton(
              icon: Icon(Icons.admin_panel_settings),
              onPressed: () async {
                final result = await showDialog(
                  context: context,
                  builder: (context) => CreateAdminDialog(),
                );
                if (result == true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Administrateur créé avec succès !'), backgroundColor: Colors.green),
                  );
                  refreshUsers();
                }
              },
            ),
          if (role == 'admin')
            IconButton(
              icon: Icon(Icons.map_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => UsersMapScreen()),
                );
              },
            ),
          if (role == 'admin')
            IconButton(
              icon: Icon(Icons.refresh),
              onPressed: refreshUsers,
            ),
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: role == null
          ? Center(child: CircularProgressIndicator())
          : role == 'admin'
              ? FutureBuilder<List<dynamic>>(
                  future: users,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator());
                    } else if (snapshot.hasError) {
                      return Center(child: Text('Erreur: \\${snapshot.error}'));
                    } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(child: Text('Aucun utilisateur'));
                    }
                    return ListView.builder(
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final user = snapshot.data![index];
                        return ListTile(
                          title: Text(user['name'] ?? ''),
                          subtitle: Text(user['email'] ?? ''),
                          trailing: IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await UserService.deleteUser(user['_id']);
                              refreshUsers();
                            },
                          ),
                          onTap: () {
                            // Pour la modification, à compléter plus tard
                          },
                        );
                      },
                    );
                  },
                )
              : FutureBuilder<Map<String, dynamic>?>(
                  future: userProfile,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator());
                    } else if (snapshot.hasError) {
                      return Center(child: Text('Erreur: \\${snapshot.error}'));
                    } else if (!snapshot.hasData || snapshot.data == null) {
                      return Center(child: Text('Profil non trouvé'));
                    }
                    final user = snapshot.data!;
                    return ListView(
                      children: [
                        ListTile(
                          leading: Icon(Icons.person),
                          title: Text(user['name'] ?? ''),
                          subtitle: Text(user['email'] ?? ''),
                        ),
                        if (user['location'] != null)
                          ListTile(
                            leading: Icon(Icons.location_on),
                            title: Text('Localisation'),
                            subtitle: Text(user['location'].toString()),
                          ),
                        // Ajoute ici d'autres infos du profil (bio, préférences, etc.)
                      ],
                    );
                  },
                ),
      floatingActionButton: role == 'admin'
          ? FloatingActionButton(
              child: Icon(Icons.add),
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
