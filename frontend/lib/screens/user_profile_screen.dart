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
      appBar: AppBar(
        title: Text('Profil de ${widget.userName}'),
        backgroundColor: Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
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
            tooltip: 'Voir le score de confiance',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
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
            'Erreur de chargement',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadUserData,
            child: Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF6C63FF),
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
      child: Column(
        children: [
          // En-tête du profil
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
              label: Text('Voir le score de confiance'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF6C63FF),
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
          
          SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFFB993FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            // Photo de profil
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.white,
              backgroundImage: _userProfile!['photo'] != null
                  ? NetworkImage('${AppConfig.apiBaseUrl}${_userProfile!['photo']}')
                  : null,
              child: _userProfile!['photo'] == null
                  ? Text(
                      (_userProfile!['name']?.toString() ?? 'U').substring(0, 1).toUpperCase(),
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF6C63FF)),
                    )
                  : null,
            ),
            SizedBox(height: 16),
            
            // Nom
            Text(
              _userProfile!['name']?.toString() ?? 'Utilisateur',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            
            // Email
            Text(
              _userProfile!['email']?.toString() ?? 'Email non disponible',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            
            // Date d'inscription
            if (_userStats != null)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Membre depuis ${DateFormat('dd/MM/yyyy').format(DateTime.parse(_userStats!['memberSince']?.toString() ?? DateTime.now().toIso8601String()))}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white60,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Statistiques',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2E2B5F)),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Activités totales',
                      (_userStats!['totalActivities'] ?? 0).toString(),
                      Icons.event,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'Créées',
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
                      'Participations',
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
        color: Color(0xFF6C63FF).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Color(0xFF6C63FF), size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF6C63FF)),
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
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Préférences',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2E2B5F)),
              ),
              SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: preferences.map<Widget>((pref) {
                  return Chip(
                    label: Text(pref['name']?.toString() ?? 'Préférence'),
                    backgroundColor: Color(0xFF6C63FF).withOpacity(0.1),
                    labelStyle: TextStyle(color: Color(0xFF6C63FF)),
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
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Disponibilités',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2E2B5F)),
              ),
              SizedBox(height: 12),
              ...availability.map<Widget>((avail) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.schedule, color: Color(0xFF6C63FF), size: 16),
                      SizedBox(width: 8),
                      Text(
                        '${avail['dayOfWeek']?.toString() ?? 'Jour'} ${avail['startTime']?.toString() ?? '00:00'} - ${avail['endTime']?.toString() ?? '00:00'}',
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
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Activités récentes',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2E2B5F)),
              ),
              SizedBox(height: 12),
              if (activities.isEmpty)
                Text(
                  'Aucune activité récente',
                  style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
                )
              else
                ...activities.map<Widget>((activity) {
                  return ListTile(
                    leading: Icon(Icons.event, color: Color(0xFF6C63FF)),
                    title: Text(activity['title']?.toString() ?? 'Activité'),
                    subtitle: Text(
                      '${activity['category']?.toString() ?? 'Catégorie'} • ${DateFormat('dd/MM/yyyy').format(DateTime.parse(activity['date']?.toString() ?? DateTime.now().toIso8601String()))}',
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