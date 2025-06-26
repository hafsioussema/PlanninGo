import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_service.dart';
import '../config.dart';
import 'interest_selection_screen.dart';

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
  List<dynamic> allPreferences = [];
  List<String> selectedPreferences = [];
  String? photoUrl;
  bool uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadAllPreferences();
    _loadProfile();
  }

  Future<void> _loadAllPreferences() async {
    try {
      final prefs = await UserService.getAllPreferences();
      setState(() {
        allPreferences = prefs;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur chargement préférences: $e')),
      );
    }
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
        bool obscureOld = true;
        bool obscureNew = true;
        bool obscureConfirm = true;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: Row(
              children: [
                Icon(Icons.lock, color: Colors.green),
                SizedBox(width: 8),
                Text('Changer le mot de passe'),
              ],
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 350,
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _oldPwd,
                      obscureText: obscureOld,
                      decoration: InputDecoration(
                        labelText: 'Ancien mot de passe',
                        prefixIcon: Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(obscureOld ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => obscureOld = !obscureOld),
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _newPwd,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        labelText: 'Nouveau mot de passe',
                        prefixIcon: Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(obscureNew ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => obscureNew = !obscureNew),
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _confirmPwd,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        labelText: 'Confirmer le mot de passe',
                        prefixIcon: Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirm ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Annuler'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                onPressed: () async {
                  if (_newPwd.text != _confirmPwd.text) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Les nouveaux mots de passe ne correspondent pas')),
                    );
                    return;
                  }
                  try {
                    await UserService.changePassword(
                      oldPassword: _oldPwd.text,
                      newPassword: _newPwd.text,
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Mot de passe changé avec succès')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erreur: ${e.toString()}')),
                    );
                  }
                },
                child: Text('Valider'),
              ),
            ],
          ),
        );
      },
    );
  }

  String getFullPhotoUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return AppConfig.apiBaseUrl + url;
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
    print('Localisation utilisateur : ${user!['location']}');
    print('photoUrl: ' + (photoUrl ?? 'null'));
    return Scaffold(
      backgroundColor: Colors.green.shade100,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.green.shade900),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(isEditing ? Icons.close : Icons.edit, color: Colors.green.shade900),
            onPressed: () => setState(() => isEditing = !isEditing),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 20),
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.white,
                  backgroundImage: uploadingPhoto
                      ? null
                      : (photoUrl != null && photoUrl!.isNotEmpty
                          ? NetworkImage(getFullPhotoUrl(photoUrl))
                          : (_profileImage != null
                              ? FileImage(_profileImage!)
                              : null)) as ImageProvider<Object>?,
                  child: uploadingPhoto
                      ? CircularProgressIndicator()
                      : ((photoUrl == null || photoUrl!.isEmpty) && _profileImage == null
                          ? Text(
                              user!['name']?.isNotEmpty == true ? user!['name'][0].toUpperCase() : '',
                              style: TextStyle(fontSize: 48, color: Colors.green),
                            )
                          : null),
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
            SizedBox(height: 16),
            Text(
              user!['name'] ?? '',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.green.shade900,
              ),
            ),
            SizedBox(height: 24),
            Card(
              margin: EdgeInsets.symmetric(horizontal: 24),
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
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
                              children: allPreferences.map<Widget>((pref) {
                                final name = pref is Map && pref['name'] != null ? pref['name'] : pref.toString();
                                final selected = selectedPreferences.contains(name);
                                return FilterChip(
                                  label: Text(name),
                                  selected: selected,
                                  onSelected: (val) {
                                    setState(() {
                                      if (val) {
                                        selectedPreferences.add(name);
                                      } else {
                                        selectedPreferences.remove(name);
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
                          _infoRow(Icons.email, "Email", user!['email'] ?? ''),
                          _infoRow(Icons.verified_user, "Rôle", user!['role'] ?? 'user'),
                          _infoRow(
                            Icons.favorite,
                            "Préférences",
                            (user != null && user!['preferences'] != null && (user!['preferences'] as List).isNotEmpty)
                              ? (user!['preferences'] as List)
                                  .map((p) => p is Map && p['name'] != null ? p['name'] : p.toString())
                                  .join(', ')
                              : 'Aucune',
                          ),
                          _infoRow(
                            Icons.access_time,
                            "Disponibilité",
                            (user!['availability'] != null && (user!['availability'] as List).isNotEmpty)
                              ? (user!['availability'] as List).join(', ')
                              : 'Aucune',
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.location_on, color: Colors.green),
                                    SizedBox(width: 8),
                                    Text(
                                      "Localisation",
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                _locationMap(user!['location']),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            SizedBox(height: 24),
            if (user!['role'] == 'user')
              ElevatedButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => InterestSelectionScreen(
                        initialSelected: selectedPreferences,
                        onSaved: _loadProfile,
                      ),
                    ),
                  );
                },
                icon: Icon(Icons.favorite),
                label: Text("Modifier mes centres d'intérêt"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _showChangePasswordDialog,
              icon: Icon(Icons.lock),
              label: Text("Changer le mot de passe"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.green),
          SizedBox(width: 12),
          Text(
            "$label : ",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: trailing ?? Text(value, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _locationMap(dynamic location) {
    if (location == null || location['coordinates'] == null || location['coordinates'].length != 2) {
      return Text('Non renseignée');
    }
    final lng = location['coordinates'][0];
    final lat = location['coordinates'][1];
    if (lng == 0 && lat == 0) {
      return Text('Non renseignée');
    }
    final locationIqToken = 'pk.95490512a23cd1ad8e75cbf6777a9eb6';
    final mapUrl =
        'https://maps.locationiq.com/v3/staticmap?key=$locationIqToken&center=$lat,$lng&zoom=16&size=300x160&markers=icon:large-red-cutout|$lat,$lng';
    return Padding(
      padding: const EdgeInsets.only(top: 2.0, bottom: 2.0),
      child: Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.network(
            mapUrl,
            width: 300,
            height: 160,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Text('Carte non disponible'),
          ),
        ),
      ),
    );
  }
} 