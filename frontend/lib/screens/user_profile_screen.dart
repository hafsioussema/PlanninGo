import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/user_service.dart';
import '../services/activity_service.dart';
import '../config.dart';
import 'trust_score_detail_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const UserProfileScreen({
    Key? key,
    required this.userId,
    required this.userName,
  }) : super(key: key);

  @override
  _UserProfileScreenState createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? _userProfile;
  Map<String, dynamic>? _userStats;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Charger le profil et les statistiques en parallèle
      final results = await Future.wait([
        UserService.getPublicProfile(widget.userId),
        UserService.getUserStats(widget.userId),
      ]);

      setState(() {
        _userProfile = results[0];
        _userStats = results[1];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        title: Text('Profile · ${widget.userName}'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF123B5C),
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        actions: [
          // Bouton pour voir le trust score
          IconButton(
            icon: Icon(Icons.verified_user),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TrustScoreDetailScreen(
                    userId: widget.userId,
                    userName: widget.userName,
                  ),
                ),
              );
            },
            tooltip: 'View trust score',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F9D8A)))
          : _error != null
              ? _buildErrorWidget()
              : _buildProfileContent(),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red),
          SizedBox(height: 16),
          Text(
            'Profile could not be loaded',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadUserData,
            child: Text('Try again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF0F9D8A),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent() {
    if (_userProfile == null) return _buildErrorWidget();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProfileHeader(),
          
          // Statistiques
          if (_userStats != null) _buildStatsSection(),
          
          // Préférences
          if (_userProfile!['preferences'] != null && 
              (_userProfile!['preferences'] as List).isNotEmpty)
            _buildPreferencesSection(),
          
          // Disponibilités
          if (_userProfile!['availability'] != null && 
              (_userProfile!['availability'] as List).isNotEmpty)
            _buildAvailabilitySection(),
          
          // Activités récentes
          if (_userStats != null && _userStats!['recentActivities'] != null)
            _buildRecentActivitiesSection(),
          
          // Bouton pour voir le trust score
          Padding(
            padding: EdgeInsets.all(16),
            child: ElevatedButton.icon(
              icon: Icon(Icons.verified_user),
              label: Text('View trust score'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF0F9D8A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TrustScoreDetailScreen(
                      userId: widget.userId,
                      userName: widget.userName,
                    ),
                  ),
                );
              },
            ),
          ),
          
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final name = _userProfile!['name']?.toString().trim() ?? 'Community member';
    final email = _userProfile!['email']?.toString().trim() ?? 'Email not available';
    final rawPhoto = _userProfile!['photo']?.toString();
    final photoUrl = rawPhoto == null || rawPhoto.isEmpty
        ? null
        : rawPhoto.startsWith('http://') || rawPhoto.startsWith('https://')
            ? rawPhoto
            : rawPhoto.startsWith('/')
                ? AppConfig.apiBaseUrl + rawPhoto
                : AppConfig.uploadsUrl + rawPhoto;
    String memberSince = '';
    if (_userStats != null && _userStats!['memberSince'] != null) {
      final date = DateTime.tryParse(_userStats!['memberSince'].toString());
      if (date != null) memberSince = DateFormat('MMM yyyy').format(date);
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF123B5C), Color(0xFF0F766E), Color(0xFF0F9D8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x18123B5C), blurRadius: 22, offset: Offset(0, 9)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              final avatar = CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white,
                backgroundImage: photoUrl == null ? null : NetworkImage(photoUrl),
                child: photoUrl == null
                    ? Text(
                        name.isEmpty ? 'C' : name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(fontSize: 31, fontWeight: FontWeight.w800, color: Color(0xFF0F9D8A)),
                      )
                    : null,
              );
              final identity = Column(
                crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                children: [
                  Text(
                    'CATALYST COMMUNITY',
                    style: TextStyle(color: Colors.white.withOpacity(0.76), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: compact ? TextAlign.center : TextAlign.left,
                    style: const TextStyle(color: Colors.white, fontSize: 26, height: 1.2, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: compact ? TextAlign.center : TextAlign.left,
                    style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 14),
                  ),
                  if (memberSince.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                      mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
                      children: [
                        const Icon(Icons.calendar_month_outlined, color: Colors.white70, size: 16),
                        const SizedBox(width: 6),
                        Text('Member since $memberSince', style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 12)),
                      ],
                    ),
                  ],
                ],
              );
              if (compact) {
                return Column(
                  children: [
                    avatar,
                    const SizedBox(height: 16),
                    identity,
                  ],
                );
              }
              return Row(
                children: [
                  avatar,
                  const SizedBox(width: 20),
                  Expanded(child: identity),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.people_alt_outlined, color: Colors.white, size: 23),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Activity at a glance',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF123B5C)),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Total activities',
                      (_userStats!['totalActivities'] ?? 0).toString(),
                      Icons.event,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'Created',
                      (_userStats!['createdActivities'] ?? 0).toString(),
                      Icons.add_circle,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Joined',
                      (_userStats!['participatedActivities'] ?? 0).toString(),
                      Icons.people,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'Messages',
                      (_userStats!['totalMessages'] ?? 0).toString(),
                      Icons.chat,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color(0xFF0F9D8A).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Color(0xFF0F9D8A), size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F9D8A)),
          ),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection() {
    final preferences = (_userProfile!['preferences'] as List?) ?? [];
    
    return Padding(
      padding: EdgeInsets.all(16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Shared interests',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF123B5C)),
              ),
              SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: preferences.map<Widget>((pref) {
                  return Chip(
                    label: Text(pref is Map ? (pref['name']?.toString() ?? 'Interest') : pref.toString()),
                    backgroundColor: Color(0xFF0F9D8A).withOpacity(0.1),
                    labelStyle: TextStyle(color: Color(0xFF0F9D8A)),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvailabilitySection() {
    final availability = (_userProfile!['availability'] as List?) ?? [];
    
    return Padding(
      padding: EdgeInsets.all(16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Availability',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF123B5C)),
              ),
              SizedBox(height: 12),
              ...availability.map<Widget>((avail) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.schedule, color: Color(0xFF0F9D8A), size: 16),
                      SizedBox(width: 8),
                      Text(
                        '${avail['dayOfWeek']?.toString() ?? 'Day'} ${avail['startTime']?.toString() ?? '00:00'} - ${avail['endTime']?.toString() ?? '00:00'}',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivitiesSection() {
    final activities = (_userStats!['recentActivities'] as List?) ?? [];
    
    return Padding(
      padding: EdgeInsets.all(16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recent activity',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF123B5C)),
              ),
              SizedBox(height: 12),
              if (activities.isEmpty)
                Text(
                  'No recent activity yet',
                  style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
                )
              else
                ...activities.map<Widget>((activity) {
                  return ListTile(
                    leading: Icon(Icons.event, color: Color(0xFF0F9D8A)),
                    title: Text(activity['title']?.toString() ?? 'Activity'),
                    subtitle: Text(
                      '${activity['category']?.toString() ?? 'Category'} • ${DateFormat('dd/MM/yyyy').format(DateTime.parse(activity['date']?.toString() ?? DateTime.now().toIso8601String()))}',
                    ),
                    dense: true,
                  );
                }).toList(),
            ],
          ),
        ),
      ),
    );
  }
} 