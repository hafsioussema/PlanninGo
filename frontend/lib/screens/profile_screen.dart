import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? user;
  bool isLoading = true;
  bool isEditing = false;
  File? _profileImage;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameController;
  late TextEditingController emailController;
  List<String> allPreferences = ['Sport', 'Musique', 'Lecture', 'Voyage', 'Cinéma']; // À remplacer par l'appel API
  List<String> selectedPreferences = [];
  String? photoUrl;
  bool uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => isLoading = true);
    try {
      final profile = await UserService.getProfile();
      setState(() {
        user = profile;
        nameController = TextEditingController(text: profile['name'] ?? '');
        emailController = TextEditingController(text: profile['email'] ?? '');
        selectedPreferences = List<String>.from((profile['preferences'] ?? []).map((p) => p is Map ? p['name'] : p.toString()));
        photoUrl = profile['photo'];
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur chargement profil: $e')),
      );
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() { uploadingPhoto = true; });
      try {
        final url = await UserService.uploadProfilePhoto(File(pickedFile.path));
        setState(() {
          _profileImage = File(pickedFile.path);
          photoUrl = url;
          uploadingPhoto = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo de profil mise à jour !')),
        );
      } catch (e) {
        setState(() { uploadingPhoto = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur upload photo: $e')),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      final updated = await UserService.updateProfile({
        'name': nameController.text,
        'email': emailController.text,
        'preferences': selectedPreferences,
      });
      setState(() {
        user = updated;
        isEditing = false;
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil mis à jour !')),
      );
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur mise à jour: $e')),
      );
    }
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final _oldPwd = TextEditingController();
        final _newPwd = TextEditingController();
        final _confirmPwd = TextEditingController();
        return AlertDialog(
          title: Text('Changer le mot de passe'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _oldPwd, obscureText: true, decoration: InputDecoration(labelText: 'Ancien mot de passe')),
              TextField(controller: _newPwd, obscureText: true, decoration: InputDecoration(labelText: 'Nouveau mot de passe')),
              TextField(controller: _confirmPwd, obscureText: true, decoration: InputDecoration(labelText: 'Confirmer le mot de passe')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Annuler')),
            ElevatedButton(onPressed: () {
              // TODO: call backend to change password
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Mot de passe changé (mock)')),
              );
            }, child: Text('Valider')),
          ],
        );
      },
    );
  }

  String getFullPhotoUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return 'http://192.168.41.80:5050$url'; // Adapter l'IP si besoin
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (user == null) {
      return Scaffold(
        body: Center(child: Text('Impossible de charger le profil.')),
      );
    }
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: Colors.green.shade700,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(user!['name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold)),
              background: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade700, Colors.greenAccent.shade400],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Hero(
                          tag: 'profile-photo',
                          child: CircleAvatar(
                            radius: 54,
                            backgroundColor: Colors.white,
                            backgroundImage: uploadingPhoto
                                ? null
                                : (_profileImage != null
                                    ? FileImage(_profileImage!)
                                    : (photoUrl != null ? NetworkImage(getFullPhotoUrl(photoUrl)) : null)) as ImageProvider<Object>?,
                            child: uploadingPhoto
                                ? CircularProgressIndicator()
                                : (_profileImage == null && (photoUrl == null || photoUrl!.isEmpty)
                                    ? Text(
                                        (user!['name'] ?? '').isNotEmpty ? user!['name'][0] : '?',
                                        style: TextStyle(fontSize: 48, color: Colors.green.shade700),
                                      )
                                    : null),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: InkWell(
                            onTap: uploadingPhoto ? null : _pickImage,
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.greenAccent,
                              child: Icon(Icons.camera_alt, size: 22, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(isEditing ? Icons.close : Icons.edit),
                onPressed: () => setState(() => isEditing = !isEditing),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: isEditing
                      ? Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: nameController,
                                decoration: const InputDecoration(labelText: 'Nom'),
                                validator: (v) => v == null || v.isEmpty ? 'Nom requis' : null,
                              ),
                              TextFormField(
                                controller: emailController,
                                decoration: const InputDecoration(labelText: 'Email'),
                                validator: (v) => v == null || v.isEmpty ? 'Email requis' : null,
                              ),
                              const SizedBox(height: 16),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Préférences', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                              Wrap(
                                spacing: 8,
                                children: allPreferences.map((pref) {
                                  final selected = selectedPreferences.contains(pref);
                                  return FilterChip(
                                    label: Text(pref),
                                    selected: selected,
                                    onSelected: (val) {
                                      setState(() {
                                        if (val) {
                                          selectedPreferences.add(pref);
                                        } else {
                                          selectedPreferences.remove(pref);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: _saveProfile,
                                child: const Text('Enregistrer'),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              leading: Icon(Icons.email),
                              title: Text('Email'),
                              subtitle: Text(user!['email'] ?? ''),
                            ),
                            ListTile(
                              leading: Icon(Icons.verified_user),
                              title: Text('Rôle'),
                              subtitle: Text(user!['role'] ?? 'user'),
                            ),
                            ListTile(
                              leading: Icon(Icons.favorite),
                              title: Text('Préférences'),
                              subtitle: Wrap(
                                spacing: 8,
                                children: selectedPreferences.isEmpty
                                    ? [Text('Aucune')]
                                    : selectedPreferences.map((p) => Chip(label: Text(p))).toList(),
                              ),
                            ),
                            ListTile(
                              leading: Icon(Icons.access_time),
                              title: Text('Disponibilité'),
                              subtitle: Text((user!['availability'] ?? []).toString()),
                            ),
                            if (user!['location'] != null)
                              ListTile(
                                leading: Icon(Icons.location_on),
                                title: Text('Localisation'),
                                subtitle: Text(user!['location'].toString()),
                              ),
                            const SizedBox(height: 12),
                            Center(
                              child: ElevatedButton.icon(
                                onPressed: _showChangePasswordDialog,
                                icon: Icon(Icons.lock),
                                label: Text('Changer le mot de passe'),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 