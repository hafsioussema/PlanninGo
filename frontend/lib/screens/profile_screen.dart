import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_service.dart';
import '../config.dart';
import 'interest_selection_screen.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import '../widgets/planningo_app_bar.dart';
import '../widgets/user_status_indicator.dart';
import 'trust_score_detail_screen.dart';
import 'user_list_screen.dart';
import 'my_approval_requests_screen.dart';
import 'trust_score_help_screen.dart';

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
        SnackBar(content: Text('Error loading preferences: $e')),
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
        SnackBar(content: Text('Error loading profile: $e')),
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
          SnackBar(content: Text('Profile photo updated!')),
        );
      } catch (e) {
        setState(() { uploadingPhoto = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading photo: $e')),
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
        const SnackBar(content: Text('Profile updated!')),
      );
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update error: $e')),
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
                Icon(Icons.lock, color: Colors.deepPurple),
                SizedBox(width: 8),
                Text('Change Password'),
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
                        labelText: 'Current Password',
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
                        labelText: 'New Password',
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
                        labelText: 'Confirm Password',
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
                child: Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                onPressed: () async {
                  if (_newPwd.text != _confirmPwd.text) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('New passwords do not match')),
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
                      SnackBar(content: Text('Password changed successfully')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: ${e.toString()}')),
                    );
                  }
                },
                child: Text('Submit'),
              ),
            ],
          ),
        );
      },
    );
  }

  String getFullPhotoUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    // Si l'URL est déjà une URL complète, la retourner telle quelle
    if (url.startsWith('http')) return url;
    // Si c'est un chemin de fichier local (commence par /uploads), ajouter l'URL de base de l'API
    if (url.startsWith('/')) {
      return AppConfig.apiBaseUrl + url;
    }
    // Si c'est un chemin de fichier local (file://), retourner une chaîne vide
    if (url.startsWith('file://')) {
      return '';
    }
    // Pour tout autre cas, retourner une chaîne vide
    return '';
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
        body: Center(child: Text('Unable to load profile.')),
      );
    }
    // --- Mock weather data ---
    final now = DateTime.now();
    final weather = [
      {'icon': Icons.wb_sunny, 'label': 'Sunny', 'temp': '28°C'},
      {'icon': Icons.cloud, 'label': 'Cloudy', 'temp': '22°C'},
      {'icon': Icons.grain, 'label': 'Windy', 'temp': '25°C'},
      {'icon': Icons.beach_access, 'label': 'Rainy', 'temp': '19°C'},
    ];
    final w = weather[now.day % weather.length];
    // ---
    return Scaffold(
      appBar: const PlanningoAppBar(title: 'Profile'),
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: MediaQuery.of(context).size.height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - MediaQuery.of(context).padding.top - kToolbarHeight,
              ),
              child: Column(
                children: [
                  SizedBox(height: 24),
                  // --- Modern header ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8),
                    child: Row(
                      children: [
                        if (user?['photoUrl'] != null)
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 60,
                                backgroundImage: NetworkImage(
                                  '${AppConfig.apiBaseUrl}${user!['photoUrl']}',
                                ),
                              ),
                              if (user != null && user!['_id'] != null)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: UserStatusIndicator(
                                    userId: user!['_id'],
                                    size: 24,
                                    showBorder: true,
                                    borderColor: Colors.white,
                                  ),
                                ),
                            ],
                          )
                        else
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 38,
                                backgroundColor: Colors.white,
                                backgroundImage: photoUrl != null && photoUrl!.isNotEmpty
                                    ? NetworkImage(getFullPhotoUrl(photoUrl))
                                    : null,
                                child: (photoUrl == null || photoUrl!.isEmpty)
                                    ? Text(
                                        user!['name']?.isNotEmpty == true ? user!['name'][0].toUpperCase() : '',
                                        style: TextStyle(fontSize: 36, color: Colors.deepPurple),
                                      )
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: InkWell(
                                  onTap: uploadingPhoto ? null : _pickImage,
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.7),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                                    ),
                                    padding: EdgeInsets.all(6),
                                    child: uploadingPhoto
                                        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                        : Icon(Icons.camera_alt, size: 22, color: Colors.deepPurple),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hello', style: TextStyle(color: Colors.white70, fontSize: 16)),
                              Row(
                                children: [
                                  Text(user!['name'] ?? '', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
                                  const SizedBox(width: 6),
                                  Text('👋', style: TextStyle(fontSize: 22)),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    user?['name'] ?? 'Chargement...',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (user != null && user!['_id'] != null) ...[
                                    const SizedBox(width: 8),
                                    UserStatusIndicator(
                                      userId: user!['_id'],
                                      size: 16,
                                      showText: true,
                                    ),
                                  ],
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(Icons.location_on, color: Colors.white70, size: 18),
                                  const SizedBox(width: 4),
                                  Text('Tunis', style: TextStyle(color: Colors.white70)),
                                  const SizedBox(width: 12),
                                  Icon(w['icon'] as IconData, color: Colors.yellowAccent, size: 18),
                                  const SizedBox(width: 2),
                                  Text(w['temp'] as String, style: TextStyle(color: Colors.white70)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24),
                  // --- Info card ---
                  Card(
                    color: Colors.white.withOpacity(0.18),
                    elevation: 8,
                    margin: EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: isEditing
                          ? Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: nameController,
                                    decoration: const InputDecoration(labelText: 'Name'),
                                    validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
                                  ),
                                  TextFormField(
                                    controller: emailController,
                                    decoration: const InputDecoration(labelText: 'Email'),
                                    validator: (v) => v == null || v.isEmpty ? 'Email is required' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text('Preferences', style: TextStyle(fontWeight: FontWeight.bold)),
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
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepPurple,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                    ),
                                    child: const Text('Save'),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _infoRow(Icons.email, "Email", user!['email'] ?? ''),
                                if (user!['role'] == 'admin')
                                  _infoRow(Icons.verified_user, "Role", user!['role'] ?? 'user'),
                                if (user!['role'] != 'admin') ...[
                                  _infoRow(
                                    Icons.favorite,
                                    "Preferences",
                                    (user != null && user!['preferences'] != null && (user!['preferences'] as List).isNotEmpty)
                                        ? (user!['preferences'] as List)
                                            .map((p) => p is Map && p['name'] != null ? p['name'] : p.toString())
                                            .join(', ')
                                        : 'None',
                                  ),
                                  _infoRow(
                                    Icons.access_time,
                                    "Availability",
                                    (user!['availability'] != null && (user!['availability'] as List).isNotEmpty)
                                        ? (user!['availability'] as List).join(', ')
                                        : 'None',
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.location_on, color: Colors.deepPurple),
                                            SizedBox(width: 8),
                                            Text(
                                              "Location",
                                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.deepPurple),
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 8),
                                        _locationMap(user!['location']),
                                      ],
                                    ),
                                  ),
                                ],
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Center(
                                    child: ElevatedButton.icon(
                                      icon: Icon(Icons.verified_user),
                                      label: Text('Voir mon score de confiance'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.deepPurple,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                      ),
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) => TrustScoreDetailScreen(
                                              userId: user!['_id'],
                                              userName: user!['name'],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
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
                                    label: Text("Edit my interests"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepPurple,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => UserListScreen(),
                                      ),
                                    );
                                  },
                                  icon: Icon(Icons.people),
                                  label: Text("Voir tous les utilisateurs"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => MyApprovalRequestsScreen(),
                                      ),
                                    );
                                  },
                                  icon: Icon(Icons.pending_actions),
                                  label: Text("Mes demandes d'approbation"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => TrustScoreHelpScreen(),
                                      ),
                                    );
                                  },
                                  icon: Icon(Icons.help_outline),
                                  label: Text("Comment améliorer mon score"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: _showChangePasswordDialog,
                                  icon: Icon(Icons.lock),
                                  label: Text("Change password"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  SizedBox(height: 32),
                ], // <-- Ce crochet ferme la liste children de la grande Column
              ), // <-- Cette parenthèse ferme la grande Column
            ),
          ),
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
          Icon(icon, color: Colors.deepPurple),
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
      return Text('Not specified');
    }
    final lng = location['coordinates'][0];
    final lat = location['coordinates'][1];
    if (lng == 0 && lat == 0) {
      return Text('Not specified');
    }
    // Utiliser OSM tile statique simple (évite dépendance LocationIQ)
    // Calcul des x/y tuiles selon la formule "Slippy map"
    final double lngD = (lng is num) ? lng.toDouble() : double.tryParse(lng.toString()) ?? 0.0;
    final double latD = (lat is num) ? lat.toDouble() : double.tryParse(lat.toString()) ?? 0.0;
    const int zoom = 16;
    final int n = 1 << zoom; // 2^zoom
    final double latClamped = latD.clamp(-85.05112878, 85.05112878);
    final double latRad = latClamped * math.pi / 180.0;
    final int xTile = ((lngD + 180.0) / 360.0 * n).floor();
    final int yTile = ((1 - (math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi)) / 2 * n).floor();
    final String mapUrl = 'https://tile.openstreetmap.org/$zoom/$xTile/$yTile.png';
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
            errorBuilder: (context, error, stackTrace) => Container(
              width: 300,
              height: 160,
              color: Colors.grey.shade200,
              alignment: Alignment.center,
              child: const Text('Map not available'),
            ),
          ),
        ),
      ),
    );
  }
} 