import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_service.dart';
import '../config.dart';
import 'interest_selection_screen.dart';
import '../services/auth_service.dart';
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
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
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

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  List<String> _normalizePreferenceNames(dynamic values) {
    if (values is! List) return [];
    return values.map<String>((value) {
      if (value is Map && value['name'] != null) return value['name'].toString();
      final raw = value.toString();
      for (final preference in allPreferences) {
        if (preference is Map) {
          final id = preference['_id']?.toString();
          final name = preference['name']?.toString();
          if (raw == id && name != null && name.isNotEmpty) return name;
          if (raw == name && name != null) return name;
        }
      }
      return raw;
    }).toSet().toList();
  }

  bool _hasLocation(dynamic location) {
    if (location is! Map || location['coordinates'] is! List) return false;
    final coordinates = location['coordinates'] as List;
    if (coordinates.length != 2) return false;
    final lng = coordinates[0] is num
        ? (coordinates[0] as num).toDouble()
        : double.tryParse(coordinates[0].toString()) ?? 0;
    final lat = coordinates[1] is num
        ? (coordinates[1] as num).toDouble()
        : double.tryParse(coordinates[1].toString()) ?? 0;
    return lng != 0 || lat != 0;
  }

  Future<void> _loadAllPreferences() async {
    try {
      final prefs = await UserService.getAllPreferences();
      if (!mounted) return;
      setState(() {
        allPreferences = prefs;
        if (user != null) selectedPreferences = _normalizePreferenceNames(user!['preferences']);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading preferences: $e')),
      );
    }
  }

  Future<void> _loadProfile() async {
    setState(() => isLoading = true);
    try {
      final profile = await UserService.getProfile();
      if (!mounted) return;
      setState(() {
        user = profile;
        nameController.text = profile['name']?.toString() ?? '';
        emailController.text = profile['email']?.toString() ?? '';
        selectedPreferences = _normalizePreferenceNames(profile['preferences']);
        photoUrl = profile['photo']?.toString();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading profile: $e')),
      );
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (pickedFile != null && mounted) {
      setState(() { uploadingPhoto = true; });
      try {
        final url = await UserService.uploadProfilePhoto(pickedFile);
        if (!mounted) return;
        setState(() {
          photoUrl = url;
          uploadingPhoto = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile photo updated!')),
        );
      } catch (e) {
        if (!mounted) return;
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
      final updates = <String, dynamic>{
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
      };
      if (allPreferences.isNotEmpty) {
        updates['preferences'] = allPreferences
            .where((preference) =>
                preference is Map &&
                selectedPreferences.contains(preference['name']?.toString()))
            .map((preference) => preference['_id'])
            .where((id) => id != null)
            .toList();
      }
      final updated = await UserService.updateProfile(updates);
      if (!mounted) return;
      setState(() {
        user = updated;
        isEditing = false;
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated!')),
      );
    } catch (e) {
      if (!mounted) return;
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
                Icon(Icons.lock, color: Color(0xFF123B5C)),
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
                  backgroundColor: Color(0xFF123B5C),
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
    if (url == null || url.trim().isEmpty) return '';
    final value = url.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    if (value.startsWith('file://')) return '';
    if (value.startsWith('/')) return AppConfig.apiBaseUrl + value;
    if (value.startsWith('uploads/')) return AppConfig.apiBaseUrl + '/' + value;
    return AppConfig.uploadsUrl + value;
  }


  Widget _profileCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(22),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5ECF2)),
        boxShadow: const [
          BoxShadow(color: Color(0x080F172A), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionHeading(String title, String subtitle, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F7F4),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: const Color(0xFF0F9D8A), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF123B5C))),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF64748B))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileAvatar() {
    final name = user?['name']?.toString().trim() ?? '';
    final initial = name.isEmpty ? 'C' : name.substring(0, 1).toUpperCase();
    final resolvedPhoto = getFullPhotoUrl(photoUrl ?? user?['photo']?.toString());

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.72), width: 2),
          ),
          child: CircleAvatar(
            radius: 43,
            backgroundColor: Colors.white,
            backgroundImage: resolvedPhoto.isNotEmpty ? NetworkImage(resolvedPhoto) : null,
            child: resolvedPhoto.isEmpty
                ? Text(initial, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Color(0xFF0F9D8A)))
                : null,
          ),
        ),
        if (user?['_id'] != null)
          Positioned(
            left: 4,
            bottom: 7,
            child: UserStatusIndicator(
              userId: user!['_id'].toString(),
              size: 17,
              showBorder: true,
              borderColor: Colors.white,
            ),
          ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 3,
            child: InkWell(
              onTap: uploadingPhoto ? null : _pickImage,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: uploadingPhoto
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.camera_alt_rounded, size: 16, color: Color(0xFF123B5C)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHero() {
    final name = user?['name']?.toString().trim() ?? '';
    final email = user?['email']?.toString().trim() ?? '';
    final isAdmin = user?['role']?.toString().toLowerCase() == 'admin';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF123B5C), Color(0xFF0F766E), Color(0xFF0F9D8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [BoxShadow(color: Color(0x20123B5C), blurRadius: 24, offset: Offset(0, 12))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -45,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.10), width: 28),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(26),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 600;
                  final identity = Column(
                    crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAdmin ? 'CATALYST · ADMIN' : 'YOUR CATALYST SPACE',
                        style: TextStyle(color: Colors.white.withOpacity(0.76), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        name.isEmpty ? 'Catalyst member' : name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: compact ? TextAlign.center : TextAlign.left,
                        style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(email, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: compact ? TextAlign.center : TextAlign.left, style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 14)),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: compact ? WrapAlignment.center : WrapAlignment.start,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _heroPill(Icons.verified_user_outlined, isAdmin ? 'Administrator' : 'Community member'),
                          _heroPill(isAdmin ? Icons.dashboard_outlined : Icons.interests_outlined, isAdmin ? 'Admin workspace' : selectedPreferences.length.toString() + ' interests'),
                        ],
                      ),
                    ],
                  );
                  final editButton = OutlinedButton.icon(
                    onPressed: () {
                      if (isEditing) {
                        _cancelEditing();
                      } else {
                        setState(() => isEditing = true);
                      }
                    },
                    icon: Icon(isEditing ? Icons.close_rounded : Icons.edit_rounded, size: 18),
                    label: Text(isEditing ? 'Cancel edit' : 'Edit profile'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withOpacity(0.65)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                  );
                  if (compact) {
                    return Column(
                      children: [
                        _buildProfileAvatar(),
                        const SizedBox(height: 18),
                        identity,
                        const SizedBox(height: 20),
                        SizedBox(width: double.infinity, child: editButton),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      _buildProfileAvatar(),
                      const SizedBox(width: 22),
                      Expanded(child: identity),
                      const SizedBox(width: 18),
                      editButton,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.13),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.17)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _cancelEditing() {
    final currentUser = user;
    if (currentUser != null) {
      nameController.text = currentUser['name']?.toString() ?? '';
      emailController.text = currentUser['email']?.toString() ?? '';
      selectedPreferences = _normalizePreferenceNames(currentUser['preferences']);
    }
    setState(() => isEditing = false);
  }

  Future<void> _openInterestSelection() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InterestSelectionScreen(
          initialSelected: selectedPreferences,
          onSaved: _loadProfile,
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Widget _buildProfileEditor() {
    return _profileCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeading('Edit your profile', 'Keep your details current so your community can recognize you.', Icons.manage_accounts_outlined),
            const SizedBox(height: 24),
            TextFormField(
              controller: nameController,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Display name', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (value) => value == null || value.trim().isEmpty ? 'Name is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.alternate_email_rounded)),
              validator: (value) {
                final email = value?.trim() ?? '';
                final at = email.indexOf('@');
                if (email.isEmpty) return 'Email is required';
                if (at <= 0 || at != email.lastIndexOf('@') || at >= email.length - 1 || !email.substring(at + 1).contains('.')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Icon(Icons.interests_outlined, color: Color(0xFF0F9D8A)),
                const SizedBox(width: 9),
                const Expanded(child: Text('Your interests', style: TextStyle(color: Color(0xFF123B5C), fontWeight: FontWeight.w800, fontSize: 15))),
                if (allPreferences.isNotEmpty)
                  Text(selectedPreferences.length.toString() + ' selected', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            if (allPreferences.isEmpty)
              const Text('Your interest categories could not be loaded right now. You can update them from the interests page.', style: TextStyle(color: Color(0xFF64748B), height: 1.4))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: allPreferences.whereType<Map>().map<Widget>((preference) {
                  final name = preference['name']?.toString() ?? '';
                  if (name.isEmpty) return const SizedBox.shrink();
                  final selected = selectedPreferences.contains(name);
                  return FilterChip(
                    label: Text(name),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          if (!selectedPreferences.contains(name)) selectedPreferences.add(name);
                        } else {
                          selectedPreferences.remove(name);
                        }
                      });
                    },
                    selectedColor: const Color(0xFFE5F7F4),
                    checkmarkColor: const Color(0xFF0F9D8A),
                    labelStyle: TextStyle(color: selected ? const Color(0xFF0F766E) : const Color(0xFF334155), fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                    side: BorderSide(color: selected ? const Color(0xFF0F9D8A) : const Color(0xFFE2E8F0)),
                  );
                }).toList(),
              ),
            const SizedBox(height: 26),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(onPressed: isLoading ? null : _saveProfile, icon: const Icon(Icons.check_rounded), label: const Text('Save changes')),
                OutlinedButton.icon(onPressed: _cancelEditing, icon: const Icon(Icons.close_rounded), label: const Text('Cancel')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileDetails() {
    final location = user?['location'];
    final hasLocation = _hasLocation(location);
    final availability = user?['availability'];
    final availabilityLabel = availability is List && availability.isNotEmpty
        ? availability.map((value) => value.toString()).join(', ')
        : 'Not added yet';
    return _profileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('About you', 'The basics of your Catalyst account.', Icons.badge_outlined),
          const SizedBox(height: 18),
          _infoRow(Icons.alternate_email_rounded, 'Email', user?['email']?.toString() ?? 'Not available'),
          const Divider(height: 1, color: Color(0xFFE8EDF2)),
          _infoRow(Icons.verified_user_outlined, 'Account type', user?['role']?.toString().toLowerCase() == 'admin' ? 'Administrator' : 'Community member'),
          if (user?['role']?.toString().toLowerCase() != 'admin') ...[
            const Divider(height: 1, color: Color(0xFFE8EDF2)),
            _infoRow(Icons.schedule_rounded, 'Availability', availabilityLabel),
            const Divider(height: 1, color: Color(0xFFE8EDF2)),
            _infoRow(Icons.place_outlined, 'Location', hasLocation ? 'Added to your profile' : 'Not added yet'),
            if (hasLocation) ...[
              const SizedBox(height: 14),
              _locationMap(location),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildInterestsCard() {
    final interests = selectedPreferences;
    return _profileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('What you love', 'Your interests help Catalyst surface activities that fit you.', Icons.auto_awesome_rounded),
          const SizedBox(height: 18),
          if (interests.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFF4F7FA), borderRadius: BorderRadius.circular(14)),
              child: const Text('No interests selected yet. Add a few to make your discovery feed more personal.', style: TextStyle(color: Color(0xFF64748B), height: 1.45)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: interests.map((interest) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: const Color(0xFFE5F7F4), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0xFFC1EDE5))),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF0F9D8A)),
                    const SizedBox(width: 6),
                    Text(interest, style: const TextStyle(color: Color(0xFF0F766E), fontWeight: FontWeight.w700, fontSize: 13)),
                  ],
                ),
              )).toList(),
            ),
          const SizedBox(height: 18),
          OutlinedButton.icon(onPressed: _openInterestSelection, icon: const Icon(Icons.tune_rounded), label: const Text('Personalize my interests')),
        ],
      ),
    );
  }

  Widget _profileActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color color = const Color(0xFF0F9D8A),
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color.withOpacity(0.10), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Color(0xFF123B5C), fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, height: 1.35)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommunityActions() {
    final isAdmin = user?['role']?.toString().toLowerCase() == 'admin';
    return _profileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('Your community', 'Manage how you discover and connect with people.', Icons.people_alt_outlined),
          const SizedBox(height: 8),
          if (!isAdmin)
            _profileActionTile(
              icon: Icons.verified_user_outlined,
              title: 'Trust score',
              subtitle: 'Review your reputation and account reliability.',
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => TrustScoreDetailScreen(userId: user!['_id'], userName: user!['name']),
                ));
              },
            ),
          _profileActionTile(
            icon: Icons.people_outline_rounded,
            title: 'Discover members',
            subtitle: 'Find people to share activities with.',
            onTap: () { Navigator.push(context, MaterialPageRoute(builder: (_) => UserListScreen())); },
          ),
          if (!isAdmin)
            _profileActionTile(
              icon: Icons.pending_actions_rounded,
              title: 'My approval requests',
              subtitle: 'Follow the status of your requests.',
              onTap: () { Navigator.push(context, MaterialPageRoute(builder: (_) => MyApprovalRequestsScreen())); },
            ),
          if (!isAdmin)
            _profileActionTile(
              icon: Icons.lightbulb_outline_rounded,
              title: 'Build trust',
              subtitle: 'Learn how to improve your trust score.',
              onTap: () { Navigator.push(context, MaterialPageRoute(builder: (_) => TrustScoreHelpScreen())); },
            ),
        ],
      ),
    );
  }

  Widget _buildAccountActions() {
    return _profileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('Account & security', 'Keep your account safe and up to date.', Icons.shield_outlined),
          const SizedBox(height: 8),
          _profileActionTile(
            icon: Icons.lock_outline_rounded,
            title: 'Change password',
            subtitle: 'Update the password used to sign in.',
            onTap: _showChangePasswordDialog,
            color: const Color(0xFF123B5C),
          ),
          const Divider(height: 1, color: Color(0xFFE8EDF2)),
          _profileActionTile(
            icon: Icons.logout_rounded,
            title: 'Sign out',
            subtitle: 'Sign out of Catalyst on this device.',
            onTap: _logout,
            color: const Color(0xFFDC2626),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: const CatalystAppBar(title: 'My Catalyst'),
        backgroundColor: const Color(0xFFF4F7FA),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (user == null) {
      return Scaffold(
        appBar: const CatalystAppBar(title: 'My Catalyst'),
        backgroundColor: const Color(0xFFF4F7FA),
        body: Center(
          child: _profileCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_off_outlined, size: 44, color: Color(0xFF0F9D8A)),
                const SizedBox(height: 12),
                const Text('Your profile could not be loaded.', style: TextStyle(color: Color(0xFF123B5C), fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Check your connection and try again.', style: TextStyle(color: Color(0xFF64748B))),
                const SizedBox(height: 16),
                FilledButton.icon(onPressed: _loadProfile, icon: const Icon(Icons.refresh_rounded), label: const Text('Try again')),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: CatalystAppBar(
        title: 'My Catalyst',
        actions: [
          IconButton(onPressed: _loadProfile, tooltip: 'Refresh profile', icon: const Icon(Icons.refresh_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      backgroundColor: const Color(0xFFF4F7FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProfileHero(),
                  const SizedBox(height: 22),
                  if (isEditing)
                    _buildProfileEditor()
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 850;
                        final isAdmin = user?['role']?.toString().toLowerCase() == 'admin';
                        final primaryColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildProfileDetails(),
                            if (!isAdmin) const SizedBox(height: 18),
                            if (!isAdmin) _buildInterestsCard(),
                          ],
                        );
                        final secondaryColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildCommunityActions(),
                            const SizedBox(height: 18),
                            _buildAccountActions(),
                          ],
                        );
                        if (!wide) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [primaryColumn, const SizedBox(height: 18), secondaryColumn],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: primaryColumn),
                            const SizedBox(width: 18),
                            Expanded(flex: 5, child: secondaryColumn),
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: 26),
                  const Center(
                    child: Text(
                      'Discover what you love. Connect with your community.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12, letterSpacing: 0.2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: const Color(0xFFF1F6FA), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: const Color(0xFF123B5C), size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                trailing ?? Text(
                  value,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF123B5C), fontSize: 14, fontWeight: FontWeight.w700, height: 1.35),
                ),
              ],
            ),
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
              width: double.infinity,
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