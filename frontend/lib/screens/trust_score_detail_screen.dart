import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../widgets/trust_score_widget.dart';
import '../widgets/trust_score_action_dialog.dart';
import '../services/trust_score_service.dart';

class TrustScoreDetailScreen extends StatefulWidget {
  final String? userId;
  final String? userName;
  const TrustScoreDetailScreen({Key? key, this.userId, this.userName}) : super(key: key);

  @override
  State<TrustScoreDetailScreen> createState() => _TrustScoreDetailScreenState();
}

class _TrustScoreDetailScreenState extends State<TrustScoreDetailScreen> {
  String? _userId;
  String? _userName;
  String? _currentUserId;
  bool _isLoading = true;
  bool _canGiveReview = false;
  Map<String, dynamic>? _levelData;
  Map<String, dynamic>? _permissionsData;
  List<dynamic> _recommendations = [];
  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  Future<void> _initUser() async {
    if (!mounted) return;
    
    // Récupérer l'ID de l'utilisateur connecté depuis SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('user_data');
    String? currentId;
    if (userDataString != null) {
      try {
        final userData = jsonDecode(userDataString);
        currentId = userData['_id'];
      } catch (e) {
        // Erreur silencieuse
      }
    }

    if (!mounted) return;

    if (widget.userId != null) {
      // Cas où on affiche le score d'un autre utilisateur
      setState(() {
        _currentUserId = currentId;
        _userId = widget.userId;
        _userName = widget.userName ?? 'Utilisateur';
        _isLoading = false;
      });
      
      // Charger infos complémentaires
      await _loadComplementaryData(currentId, widget.userId!);
    } else {
      // Cas où on affiche son propre score
      String? name;
      if (userDataString != null) {
        try {
          final userData = jsonDecode(userDataString);
          name = userData['name'];
        } catch (e) {
          // Erreur silencieuse
        }
      }
      
      if (mounted) {
        setState(() {
          _currentUserId = currentId;
          _userId = currentId;
          _userName = name ?? 'Moi';
          _isLoading = false;
          _canGiveReview = false; // On ne peut pas s'évaluer soi-même
        });
      }
      if (currentId != null) {
        await _loadComplementaryData(currentId, currentId);
      }
    }
  }

  Future<void> _loadComplementaryData(String? currentId, String targetUserId) async {
    // Vérifier si on peut donner un avis
    if (currentId != null && currentId != targetUserId) {
      final canReview = await TrustScoreService.canGiveReview(targetUserId);
      if (mounted) {
        setState(() {
          _canGiveReview = canReview;
        });
      }
    }
    // Charger niveau, permissions, recommandations
    try {
      final results = await Future.wait([
        TrustScoreService.getTrustLevel(targetUserId),
        TrustScoreService.getPermissions(targetUserId),
        TrustScoreService.getRecommendations(targetUserId),
      ]);
      if (mounted) {
        setState(() {
          _levelData = results[0]['data'];
          _permissionsData = results[1]['data'];
          _recommendations = (results[2]['data']?['recommendations'] as List?) ?? [];
        });
      }
    } catch (_) {}
  }

  void _showActionDialog() async {
    if (_userId == null) return;
    await showDialog(
      context: context,
      builder: (context) => TrustScoreActionDialog(userId: _userId!, userName: _userName ?? 'Utilisateur'),
    );
    setState(() {}); // Rafraîchir le widget après action
  }

  bool get _isOwnProfile {
    return _currentUserId != null && _userId != null && _currentUserId == _userId;
  }

  @override
  Widget build(BuildContext context) {
    
    if (_isLoading || _userId == null || _currentUserId == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Score de confiance')),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    // Vérifier si c'est le profil de l'utilisateur connecté
    final isOwnProfile = _currentUserId == _userId;
    
    return Scaffold(
      appBar: AppBar(title: Text('Score de confiance')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            TrustScoreWidget(userId: _userId!),
            const SizedBox(height: 16),
            if (_levelData != null) _buildLevelChip(),
            // Afficher permissions et recommandations uniquement pour son propre profil
            if (isOwnProfile && _permissionsData != null) _buildPermissionsCard(),
            if (isOwnProfile && _recommendations.isNotEmpty) _buildRecommendations(),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Recalculer le score'),
                onPressed: () async {
                  if (_userId == null) return;
                  await TrustScoreService.recalculate(_userId!);
                  setState(() {});
                  await _loadComplementaryData(_currentUserId, _userId!);
                },
              ),
            ),
            const SizedBox(height: 16),
            // N'afficher le bouton d'action que si ce n'est pas le profil de l'utilisateur connecté
            if (!isOwnProfile && _canGiveReview)
              ElevatedButton.icon(
                icon: const Icon(Icons.edit),
                label: const Text('Donner un avis ou signaler'),
                onPressed: _showActionDialog,
              ),
            if (!isOwnProfile && !_canGiveReview)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Vous ne pouvez donner un avis qu\'aux personnes avec qui vous avez une relation (amis, participants aux mêmes événements, créateurs d\'événements).',
                        style: TextStyle(color: Colors.orange.shade700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLevelChip() {
    final color = (_levelData != null ? _levelData!['color'] as String? : null) ?? '#888888';
    Color parsed = Colors.grey;
    try {
      parsed = Color(int.parse('FF' + color.substring(1), radix: 16));
    } catch (_) {}
    return Row(
      children: [
        Chip(
          avatar: Icon(Icons.star, color: parsed),
          label: Text('${_levelData != null ? _levelData!['level'] : ''} • ${_levelData != null ? _levelData!['description'] : ''}'),
        ),
      ],
    );
  }

  Widget _buildPermissionsCard() {
    final p = _permissionsData != null ? (_permissionsData!['permissions'] ?? _permissionsData) : null;
    if (p == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Permissions', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _permRow('Créer un événement', p['canCreateEvent'] == true),
            _permRow('Créer un événement premium', p['canCreatePremiumEvent'] == true),
            _permRow('Modérer des événements', p['canModerateEvents'] == true),
            Row(
              children: [
                const Icon(Icons.event_available, size: 18),
                const SizedBox(width: 8),
                Text('Max événements / semaine: ${p['maxEventsPerWeek'] ?? '-'}'),
              ],
            ),
            _permRow('Inviter des utilisateurs', p['canInviteUsers'] == true),
          ],
        ),
      ),
    );
  }

  Widget _permRow(String label, bool ok) {
    return Row(
      children: [
        Icon(ok ? Icons.check_circle : Icons.cancel, color: ok ? Colors.green : Colors.red, size: 18),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }

  Widget _buildRecommendations() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recommandations', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._recommendations.map((r) {
              final msg = r['message']?.toString() ?? '';
              final priority = (r['priority']?.toString() ?? 'medium');
              Color c = Colors.orange;
              if (priority == 'critical') c = Colors.red;
              if (priority == 'high') c = Colors.deepOrange;
              if (priority == 'low') c = Colors.green;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  children: [
                    Icon(Icons.tips_and_updates, color: c, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(msg)),
                    Container(
                      decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      child: Text(priority, style: TextStyle(color: c, fontSize: 12)),
                    )
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
