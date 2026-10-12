import 'package:flutter/material.dart';
import '../services/activity_service.dart';
import '../services/user_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'create_event_screen.dart';
import 'event_details_screen.dart';
import 'user_profile_screen.dart';
import '../config.dart';
import 'dart:ui';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import 'package:intl/intl.dart';
import 'day_program_screen.dart';

class HomeMainContent extends StatefulWidget {
  final VoidCallback? onOpenMenu;

  const HomeMainContent({Key? key, this.onOpenMenu}) : super(key: key);

  @override
  State<HomeMainContent> createState() => _HomeMainContentState();
}

class _HomeMainContentState extends State<HomeMainContent> {
  late Future<List<dynamic>> _activitiesFuture;
  List<dynamic> _allActivities = [];
  String _searchQuery = '';
  String? _selectedCategory;
  String? _userId;
  int _pendingRequestsCount = 0;
  List<Map<String, dynamic>> _pendingRequests = [];
  final ActivityService _activityService = ActivityService();
  List<dynamic> _planning = [];
  bool _loadingPlanning = false;
  List<String> _favorites = [];
  List<String> _preferredCategories = [];
  String _homeUserName = '';
  String? _homeUserPhoto;

  Future<void> _reportUserFromEvent({required String targetUserId, required String activityId}) async {
    final TextEditingController reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Signaler'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Expliquez la raison de votre signalement'),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Raison', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Signaler')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ReportService.createUserReport(
        targetUserId: targetUserId,
        reason: reasonCtrl.text.trim().isEmpty ? 'report' : reasonCtrl.text.trim(),
        reportedContent: activityId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signalement envoyé'), backgroundColor: Colors.orange));
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('409')
          ? 'Vous avez déjà signalé cet utilisateur pour cet événement'
          : e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
  }

  Future<void> _reportCreator(dynamic event) async {
    final String? creatorId = (event['creator'] is String)
        ? event['creator']
        : (event['creator'] is Map ? event['creator']['_id']?.toString() : null);
    final String? activityId = event['_id']?.toString();
    if (creatorId == null || activityId == null || creatorId == _userId) return;
    await _reportUserFromEvent(targetUserId: creatorId, activityId: activityId);
  }

  Future<void> _reportParticipantDialog(dynamic event) async {
    final String? activityId = event['_id']?.toString();
    if (activityId == null) return;
    final List participants = event['participants'] as List? ?? [];
    final candidates = participants.where((p) {
      final pid = p is String ? p : (p is Map ? p['_id'] : null);
      return pid != null && pid.toString() != _userId;
    }).toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aucun participant à signaler')));
      return;
    }
    final selectedId = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Signaler un participant'),
        content: SizedBox(
          width: MediaQuery.of(ctx).size.width * 0.8,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: candidates.length,
            itemBuilder: (_, i) {
              final p = candidates[i];
              final pid = p is String ? p : (p is Map ? p['_id']?.toString() : null);
              final pname = p is Map && p['name'] != null ? p['name'] : 'Participant';
              return ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(pname.toString()),
                trailing: const Icon(Icons.report, color: Colors.red),
                onTap: () => Navigator.pop(ctx, pid),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer'))],
      ),
    );
    if (selectedId != null) {
      await _reportUserFromEvent(targetUserId: selectedId, activityId: activityId);
    }
  }

  @override
  void initState() {
    super.initState();
    _activitiesFuture = ActivityService.getAllActivities();
    _activitiesFuture.then((data) => setState(() => _allActivities = data));
    _loadUserId();
    _loadPendingRequests();
    _loadFavorites();
    _loadPersonalization();
  }

  Future<void> _loadPersonalization() async {
    Map<String, dynamic> profile = {};
    List<dynamic> allPreferences = [];

    try {
      profile = await UserService.getProfile();
    } catch (_) {
      // Keep the page usable even if profile details are temporarily unavailable.
    }

    try {
      allPreferences = await UserService.getAllPreferences();
    } catch (_) {
      // Activity discovery still works without personalized ranking.
    }

    final names = <String>[];
    final selected = profile['preferences'];
    if (selected is List) {
      for (final value in selected) {
        if (value is Map && value['name'] != null) {
          names.add(value['name'].toString());
        } else {
          final id = value.toString();
          for (final preference in allPreferences) {
            if (preference is Map && preference['_id']?.toString() == id) {
              final name = preference['name']?.toString();
              if (name != null && name.isNotEmpty) names.add(name);
            }
          }
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _homeUserName = profile['name']?.toString() ?? '';
      _homeUserPhoto = profile['photo']?.toString();
      _preferredCategories = names
          .map((value) => value.trim().toLowerCase())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();
    });
  }

  Future<void> _loadUserId() async {
    final user = await AuthService.getUser();
    setState(() {
      _userId = user?['_id']?.toString();
    });
  }

  Future<void> _loadPendingRequests() async {
    final user = await AuthService.getUser();
    final userId = user?['_id']?.toString();
    if (userId == null) return;
    final activities = await ActivityService.getAllActivities();
    final myEvents = activities.where((a) {
      final creatorId = a['creator'] is String
          ? a['creator']
          : (a['creator'] is Map && a['creator']['_id'] != null ? a['creator']['_id'] : null);
      return creatorId == userId;
    }).toList();
    final pending = <Map<String, dynamic>>[];
    for (var event in myEvents) {
      final pendingList = event['pendingParticipants'] as List? ?? [];
      for (var p in pendingList) {
        String userName = 'Utilisateur';
        String? userEmail;
        
        if (p is Map) {
          userName = p['name'] ?? p['firstName'] ?? p['lastName'] ?? 'Utilisateur';
          userEmail = p['email'];
        } else if (p is String) {
          // Si c'est juste un ID, on pourrait récupérer les infos utilisateur
          // Pour l'instant, on garde 'Utilisateur' comme fallback
          userName = 'Utilisateur';
        }
        
        pending.add({
          'eventId': event['_id'],
          'eventTitle': event['title'],
          'userId': p is String ? p : (p is Map ? p['_id'] : null),
          'userName': userName,
          'userEmail': userEmail,
        });
      }
    }
    setState(() {
      _pendingRequests = pending;
      _pendingRequestsCount = pending.length;
    });
  }

  Future<void> _loadFavorites() async {
    try {
      final favs = await UserService.getFavorites();
      setState(() {
        _favorites = favs.map((f) => f['_id']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
      });
    } catch (e) {
      // ignore
    }
  }

  Future<void> _toggleFavorite(String activityId) async {
    if (_favorites.contains(activityId)) {
      await UserService.removeFavorite(activityId);
    } else {
      await UserService.addFavorite(activityId);
    }
    await _loadFavorites();
  }

  void _showPendingRequestsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Participation Requests'),
          content: _pendingRequests.isEmpty
              ? const Text('No pending requests.')
              : SizedBox(
                  width: MediaQuery.of(context).size.width * 0.85,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _pendingRequests.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final req = _pendingRequests[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Colors.orange[100],
                                  child: Icon(Icons.person_outline, color: Colors.orange, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        req['userName'] ?? 'Utilisateur', 
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Event: ${req['eventTitle'] ?? ''}', 
                                        style: const TextStyle(color: Colors.black54, fontSize: 14)
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.orange[100],
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.orange[300] ?? Colors.orange, width: 1),
                                  ),
                                  child: Text(
                                    'En attente', 
                                    style: TextStyle(fontSize: 12, color: Colors.orange[700], fontWeight: FontWeight.w500)
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    icon: const Icon(Icons.visibility, color: Colors.white, size: 18),
                                    label: const Text('Voir profil'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(0xFF0F9D8A),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => UserProfileScreen(
                                            userId: req['userId'],
                                            userName: req['userName'] ?? 'Utilisateur',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    icon: const Icon(Icons.check, color: Colors.white, size: 18),
                                    label: const Text('Accepter'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green[600],
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      elevation: 2,
                                    ),
                                    onPressed: () async {
                                      await ActivityService.acceptParticipant(req['eventId'], req['userId']);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Participant accepté'), backgroundColor: Colors.green),
                                      );
                                      Navigator.of(context).pop();
                                      _loadPendingRequests();
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    icon: const Icon(Icons.close, color: Colors.white, size: 18),
                                    label: const Text('Refuser'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red[600],
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      elevation: 2,
                                    ),
                                    onPressed: () async {
                                      await ActivityService.rejectParticipant(req['eventId'], req['userId']);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Demande refusée'), backgroundColor: Colors.red),
                                      );
                                      Navigator.of(context).pop();
                                      _loadPendingRequests();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        );
      },
    );
  }

  String _categoryKey(String value) {
    final text = value.trim().toLowerCase();
    if (text.contains('sport') || text.contains('fitness') || text.contains('outdoor') || text.contains('plein air')) return 'sports';
    if (text.contains('music') || text.contains('musique') || text.contains('concert')) return 'music';
    if (text.contains('art') || text.contains('culture') || text.contains('cultural') || text.contains('culturel')) return 'culture';
    if (text.contains('business') || text.contains('network') || text.contains('profession')) return 'business';
    if (text.contains('education') || text.contains('learning') || text.contains('apprentissage') || text.contains('workshop')) return 'education';
    if (text.contains('food') || text.contains('cuisine') || text.contains('gastronomie')) return 'food';
    if (text.contains('entertainment') || text.contains('divertissement') || text.contains('game') || text.contains('jeux')) return 'entertainment';
    if (text.contains('travel') || text.contains('voyage')) return 'travel';
    return text.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _matchesPreferredInterest(dynamic activity) {
    if (_preferredCategories.isEmpty) return false;
    final category = _categoryKey(activity['category']?.toString() ?? '');
    if (category.isEmpty) return false;
    return _preferredCategories.any((interest) => _categoryKey(interest) == category);
  }

  List<dynamic> get _filteredActivities {
    if (_userId == null) return [];
    final now = DateTime.now();
    
    final filtered = _allActivities.where((a) {
      // Filtrer par date (exclure les événements passés)
      if (a['date'] != null) {
        final eventDate = DateTime.tryParse(a['date']);
        if (eventDate != null && eventDate.isBefore(now)) {
          return false; // Exclure les événements passés
        }
      }

      // Filtrer par créateur (exclure ses propres événements)
      final creatorId = a['creator'] is String
          ? a['creator']
          : (a['creator'] is Map && a['creator']['_id'] != null ? a['creator']['_id'] : null);
      if (creatorId == null) return false;
      if (creatorId == _userId) return false;

      // Filtrer par catégorie si une catégorie est sélectionnée
      if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
        final eventCategory = a['category']?.toString().toLowerCase().trim();
        final selectedCategory = _selectedCategory?.toLowerCase().trim();
        
        // Vérifier si la catégorie de l'événement correspond à la catégorie sélectionnée
        // On fait une correspondance insensible à la casse et on ignore les espaces
        if (eventCategory == null || eventCategory != selectedCategory) {
          return false;
        }
      }

      // Filtrer par recherche si une requête est entrée
      if (_searchQuery.isNotEmpty) {
        final title = (a['title'] ?? '').toString().toLowerCase();
        if (!title.contains(_searchQuery.toLowerCase())) {
          return false;
        }
      }

      return true;
    }).toList();

    // Put activities matching saved interests first, then order each group by date.
    // Non-matching activities remain discoverable below the recommendations.
    filtered.sort((a, b) {
      final rankDifference =
          (_matchesPreferredInterest(a) ? 0 : 1).compareTo(_matchesPreferredInterest(b) ? 0 : 1);
      if (rankDifference != 0) return rankDifference;

      final dateA = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(2100);
      final dateB = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(2100);
      return dateA.compareTo(dateB);
    });
    return filtered;
  }

  Future<List<dynamic>> fetchActivities() async {
    final response = await http.get(Uri.parse(AppConfig.eventsApiUrl));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors du chargement des événements');
    }
  }

  Future<void> _showDateSelectorAndGenerateProgram() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      initialDateRange: DateTimeRange(start: now, end: now.add(Duration(days: 1))),
    );
    if (picked != null) {
      // Génère la liste des dates entre start et end (inclus)
      final dates = <String>[];
      DateTime current = picked.start;
      while (!current.isAfter(picked.end)) {
        dates.add(DateFormat('yyyy-MM-dd').format(current));
        current = current.add(Duration(days: 1));
      }
      await _generateProgram(selectedDates: dates);
    }
  }

  Future<void> _generateProgram({List<String>? selectedDates}) async {
    setState(() { _loadingPlanning = true; });
    try {
      final planning = await _activityService.generateProgram(dates: selectedDates);
      setState(() { _planning = planning; });
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (ctx) => DayProgramScreen(planning: planning),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la génération du programme')),
      );
    } finally {
      setState(() { _loadingPlanning = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF123B5C), Color(0xFF0F9D8A), Color(0xFF65DCC8)],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
          children: [
            _buildHeader(context),
            _buildDiscoveryHero(),
            _buildSearchBar(context),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFFF4F7FA),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.only(top: 20, bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCategorySelector(),
                  const SizedBox(height: 12),
                  _buildSectionHeading(
                    _preferredCategories.isNotEmpty
                        ? 'Picked for your interests'
                        : 'Experiences worth discovering',
                    _preferredCategories.isNotEmpty
                        ? 'Ideas selected around the things you enjoy.'
                        : 'Find an activity, then turn it into a shared experience.',
                  ),
                  const SizedBox(height: 12),
                  _buildEventsCarousel(),
                  const SizedBox(height: 28),
                  _buildSectionHeading(
                    'More ways to connect',
                    'Discover other activities and meet people along the way.',
                  ),
                  const SizedBox(height: 12),
                  _buildEventsList(),
                  const SizedBox(height: 26),
                  _buildPopularEvents(),
                  const SizedBox(height: 4),
                  _buildSectionHeading(
                    'Your upcoming plans',
                    'Activities you have already joined.',
                  ),
                  const SizedBox(height: 10),
                  _buildMyEventsTab(),
                  const SizedBox(height: 8),
                  _buildFavoritesSection(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    child: Text(
                      'Good plans become great memories when they are shared.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    final name = _homeUserName.trim();
    final photo = _homeUserPhoto;
    String photoUrl = '';
    if (photo != null && photo.isNotEmpty) {
      if (photo.startsWith('http://') || photo.startsWith('https://')) {
        photoUrl = photo;
      } else if (photo.startsWith('/')) {
        photoUrl = AppConfig.apiBaseUrl + photo;
      } else {
        photoUrl = AppConfig.uploadsUrl + photo;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Row(
        children: [
          if (widget.onOpenMenu != null) ...[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22123B5C),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: IconButton(
                tooltip: 'Open navigation menu',
                onPressed: widget.onOpenMenu,
                icon: const Icon(Icons.menu_rounded, color: Color(0xFF123B5C), size: 24),
              ),
            ),
            const SizedBox(width: 12),
          ],
          CircleAvatar(
            radius: 27,
            backgroundColor: Colors.white.withOpacity(0.18),
            backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
            child: photoUrl.isEmpty
                ? const Icon(Icons.person_outline_rounded, color: Colors.white, size: 27)
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: TextStyle(color: Colors.white.withOpacity(0.78), fontSize: 14)),
                const SizedBox(height: 3),
                Text(
                  name.isEmpty ? 'Welcome to Catalyst' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                ),
                const SizedBox(height: 4),
                Text(
                  _preferredCategories.isEmpty
                      ? 'Find your next shared experience'
                      : 'Discover more of what you love',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withOpacity(0.78), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: IconButton(
                  tooltip: 'Pending requests',
                  icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                  onPressed: _showPendingRequestsDialog,
                ),
              ),
              if (_pendingRequestsCount > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                    child: Text(
                      _pendingRequestsCount.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoveryHero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF9FFFE), Color(0xFFE5F7F4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.65)),
          boxShadow: const [
            BoxShadow(color: Color(0x18000000), blurRadius: 18, offset: Offset(0, 7)),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 540;
            final message = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F9D8A).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'DISCOVER · CONNECT · EXPERIENCE',
                    style: TextStyle(color: Color(0xFF0F766E), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Your interests are the start of something great.',
                  style: TextStyle(color: Color(0xFF123B5C), fontSize: 24, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.45),
                ),
                const SizedBox(height: 9),
                Text(
                  _preferredCategories.isEmpty
                      ? 'Explore activities, meet new people and turn free time into shared memories.'
                      : 'We’ll bring your favourite kinds of activities closer, with more ways to meet people who enjoy them too.',
                  style: const TextStyle(color: Color(0xFF526579), fontSize: 14, height: 1.5),
                ),
              ],
            );
            final planButton = FilledButton.icon(
              onPressed: _loadingPlanning ? null : _showDateSelectorAndGenerateProgram,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Plan my weekend'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F9D8A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              ),
            );
            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  message,
                  const SizedBox(height: 18),
                  SizedBox(width: double.infinity, child: planButton),
                ],
              );
            }
            return Row(
              children: [
                Expanded(flex: 7, child: message),
                const SizedBox(width: 22),
                Expanded(flex: 3, child: Align(alignment: Alignment.centerRight, child: planButton)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeading(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF123B5C),
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Color(0xFF0F9D8A).withOpacity(0.4), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: TextField(
              style: TextStyle(
                color: Color(0xFF123B5C),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
              cursorColor: Color(0xFF0F9D8A),
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search activities, workshops, sports...',
                hintStyle: TextStyle(
                  color: Color(0xFF123B5C).withOpacity(0.5),
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
                border: InputBorder.none,
                prefixIcon: Icon(Icons.search, color: Color(0xFF0F9D8A), size: 26),
                contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 18),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    final categoryItems = [
      {"_id": "", "name": "All activities", "icon": "🌐"},
      {"_id": "Sports", "name": "Sports", "icon": "⚽"},
      {"_id": "Music", "name": "Music", "icon": "🎵"},
      {"_id": "Art", "name": "Arts", "icon": "🎨"},
      {"_id": "Culture", "name": "Culture", "icon": "🏛️"},
      {"_id": "Business", "name": "Networking", "icon": "💼"},
      {"_id": "Education", "name": "Workshops", "icon": "📚"},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Explore by category',
            style: TextStyle(
              color: Color(0xFF123B5C),
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x080F2940),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: DropdownButtonFormField<String>(
              value: _selectedCategory ?? '',
              isExpanded: true,
              dropdownColor: Colors.white,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0F766E)),
              style: const TextStyle(
                color: Color(0xFF123B5C),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Choose an activity type',
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.tune_rounded, color: Color(0xFF0F766E)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFF0F9D8A), width: 1.4),
                ),
              ),
              items: categoryItems.map<DropdownMenuItem<String>>((category) {
                return DropdownMenuItem<String>(
                  value: category['_id']?.toString() ?? '',
                  child: Row(
                    children: [
                      Text(category['icon']?.toString() ?? '📌'),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          category['name']?.toString() ?? 'Other',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedCategory = newValue?.isEmpty ?? true ? null : newValue;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsCarousel() {
    return SizedBox(
      height: 322,
      child: FutureBuilder<List<dynamic>>(
        future: _activitiesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _shimmerCarousel();
          }
          if (snapshot.hasError) {
            return _errorWidget('Erreur de chargement');
          }
          final activities = _filteredActivities;
          if (activities.isEmpty) {
            return _emptyWidget('Aucun événement');
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: activities.length > 5 ? 5 : activities.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) {
              final event = activities[i];
              return _eventCard(event, highlight: true);
            },
          );
        },
      ),
    );
  }

  Widget _buildEventsList() {
    return SizedBox(
      height: 308,
      child: FutureBuilder<List<dynamic>>(
        future: _activitiesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _shimmerList();
          }
          if (snapshot.hasError) {
            return _errorWidget('Erreur de chargement');
          }
          final activities = _filteredActivities;
          if (activities.isEmpty) {
            return _emptyWidget('Aucun événement');
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: activities.length > 10 ? 10 : activities.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) {
              final event = activities[activities.length - 1 - i];
              return _eventCard(event, highlight: false);
            },
          );
        },
      ),
    );
  }

  Widget _shimmerCarousel() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(width: 16),
      itemBuilder: (context, i) => _shimmerCard(highlight: true),
    );
  }

  Widget _shimmerList() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(width: 16),
      itemBuilder: (context, i) => _shimmerCard(highlight: false),
    );
  }

  Widget _shimmerCard({bool highlight = false}) {
    return Container(
      width: highlight ? 320 : 220,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7EDF3)),
        boxShadow: const [BoxShadow(color: Color(0x0C123B5C), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: highlight ? 140 : 100,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F7F4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 18, width: 120, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(5))),
                SizedBox(height: 8),
                Container(height: 14, width: 80, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(5))),
                SizedBox(height: 8),
                Container(height: 14, width: 60, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(5))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorWidget(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFF0F766E), size: 40),
          SizedBox(height: 8),
          Text(message, style: const TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _emptyWidget(String message) {
    return Center(
      child: Text(message, style: const TextStyle(color: Color(0xFF64748B))),
    );
  }

  Widget _eventCard(dynamic event, {bool highlight = false, bool showPopular = false, bool showPending = false, bool fillWidth = false}) {
    final imageUrl = AppConfig.eventImageUrl(event);
    final date = event['date'] != null ? DateTime.tryParse(event['date'].toString()) : null;
    final isNew = date != null && DateTime.now().difference(date).inDays >= 0 && DateTime.now().difference(date).inDays < 3;
    final creatorId = event['creator'] is String
        ? event['creator']
        : (event['creator'] is Map && event['creator']['_id'] != null ? event['creator']['_id'] : null);
    final isCreator = creatorId?.toString() == _userId;
    final participants = event['participants'] as List? ?? [];
    final pendingParticipants = event['pendingParticipants'] as List? ?? [];
    final isParticipant = participants.any((p) {
      if (p is String) return p == _userId;
      if (p is Map && p['_id'] != null) return p['_id'].toString() == _userId;
      return false;
    });
    final isPending = pendingParticipants.any((p) {
      if (p is String) return p == _userId;
      if (p is Map && p['_id'] != null) return p['_id'].toString() == _userId;
      return false;
    });
    final activityId = event['_id']?.toString() ?? '';
    final isFavorite = _favorites.contains(activityId);
    final title = (event['title'] ?? 'Untitled activity').toString();
    final category = (event['category'] ?? 'Activity').toString();
    final city = (event['city'] ?? '').toString().trim();
    final dateLabel = date == null ? 'Date to be confirmed' : DateFormat('EEE, d MMM').format(date);
    final cardHeight = highlight ? 302.0 : 288.0;
    final imageHeight = highlight ? 128.0 : 108.0;

    Widget circleAction({
      required IconData icon,
      required String tooltip,
      required VoidCallback onPressed,
      Color iconColor = const Color(0xFF123B5C),
    }) {
      return Padding(
        padding: const EdgeInsets.only(left: 5),
        child: Material(
          color: Colors.white.withOpacity(0.95),
          shape: const CircleBorder(),
          child: SizedBox(
            width: 34,
            height: 34,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              tooltip: tooltip,
              onPressed: onPressed,
              icon: Icon(icon, size: 18, color: iconColor),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: fillWidth ? double.infinity : (highlight ? 316 : 268),
      height: cardHeight,
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x14123B5C),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE7EDF3)),
        ),
        child: InkWell(
          onTap: () => _showEventDetails(event),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: imageHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imageUrl != null)
                      Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFE8F7F4),
                          child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF0F766E), size: 38),
                        ),
                      )
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFE4F6F2), Color(0xFFF3F8FC)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Center(
                          child: Icon(Icons.event_available_rounded, color: Color(0xFF0F766E), size: 38),
                        ),
                      ),
                    Positioned(
                      left: 10,
                      right: 8,
                      top: 8,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isNew || showPopular)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(
                                color: showPopular ? const Color(0xFFFFF3D7) : const Color(0xFFE8F7F4),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (showPopular) const Icon(Icons.star_rounded, size: 13, color: Color(0xFFB7791F)),
                                  if (showPopular && isNew) const SizedBox(width: 3),
                                  if (!showPopular && isNew) const Icon(Icons.auto_awesome_rounded, size: 12, color: Color(0xFF0F766E)),
                                  if (showPopular || isNew) const SizedBox(width: 4),
                                  Text(
                                    showPopular ? 'Popular' : 'New',
                                    style: TextStyle(
                                      color: showPopular ? const Color(0xFF8A5A10) : const Color(0xFF0F766E),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Spacer(),
                          circleAction(
                            icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            tooltip: isFavorite ? 'Remove from saved' : 'Save activity',
                            iconColor: isFavorite ? const Color(0xFFE54865) : const Color(0xFF123B5C),
                            onPressed: () async {
                              await _toggleFavorite(activityId);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isFavorite ? 'Removed from saved activities' : 'Saved for later'),
                                  backgroundColor: const Color(0xFF123B5C),
                                ),
                              );
                            },
                          ),
                          circleAction(
                            icon: Icons.ios_share_rounded,
                            tooltip: 'Share activity',
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Share link copied'),
                                  backgroundColor: Color(0xFF123B5C),
                                ),
                              );
                            },
                          ),
                          if (!isCreator)
                            circleAction(
                              icon: Icons.flag_outlined,
                              tooltip: 'Report organizer',
                              iconColor: const Color(0xFFB42318),
                              onPressed: () => _reportCreator(event),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 9,
                      left: 10,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 170),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF123B5C).withOpacity(0.92),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 11, 13, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFF123B5C),
                          fontSize: highlight ? 16 : 15,
                          height: 1.18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF0F766E)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              dateLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      if (city.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 15, color: Color(0xFF0F766E)),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.people_alt_outlined, size: 15, color: Color(0xFF64748B)),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${participants.length} going',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (isCreator && pendingParticipants.isNotEmpty && showPending)
                            IconButton(
                              tooltip: 'View join requests',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _showPendingDialog(event),
                              icon: const Icon(Icons.group_add_rounded, color: Color(0xFFB7791F), size: 20),
                            )
                          else if (isCreator)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F7F4),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Text('Hosting', style: TextStyle(color: Color(0xFF0F766E), fontSize: 11, fontWeight: FontWeight.w800)),
                            )
                          else if (isParticipant || isPending)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F7F4),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                isParticipant ? 'Joined' : 'Pending',
                                style: const TextStyle(color: Color(0xFF0F766E), fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            )
                          else
                            FilledButton(
                              onPressed: () async {
                                try {
                                  await ActivityService.joinActivity(event['_id']);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Your request has been sent'),
                                      backgroundColor: Color(0xFF0F766E),
                                    ),
                                  );
                                  setState(() {
                                    pendingParticipants.add(_userId);
                                  });
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                                  );
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF123B5C),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                minimumSize: const Size(0, 34),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                              child: const Text('Join'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEventDetails(dynamic event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final date = event['date'] != null ? DateTime.tryParse(event['date']) : null;
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 16)],
              ),
              padding: EdgeInsets.all(24),
              child: ListView(
                controller: scrollController,
                children: [
                  Center(
                    child: Container(
                      width: 60,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(event['title'] ?? 'No title', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF123B5C))),
                  SizedBox(height: 8),
                  if (date != null)
                    Row(
                      children: [
                        Icon(Icons.calendar_today, color: Color(0xFF123B5C), size: 18),
                        SizedBox(width: 6),
                        Text('${date.day}/${date.month}/${date.year}', style: TextStyle(color: Color(0xFF123B5C))),
                      ],
                    ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.place, color: Color(0xFF123B5C), size: 18),
                      SizedBox(width: 6),
                      Text(event['city'] ?? 'Lieu inconnu', style: TextStyle(color: Color(0xFF123B5C))),
                    ],
                  ),
                  SizedBox(height: 16),
                  if (event['description'] != null)
                    Text(event['description'], style: TextStyle(fontSize: 16)),
                  SizedBox(height: 16),
                  if (event['creator'] != null && event['creator']['name'] != null)
                    Row(
                      children: [
                        Icon(Icons.person, color: Color(0xFF123B5C), size: 18),
                        SizedBox(width: 6),
                        Text('Créateur: ${event['creator']['name']}', style: TextStyle(color: Color(0xFF123B5C))),
                      ],
                    ),
                  SizedBox(height: 16),
                  if (event['participants'] != null)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var p in event['participants'])
                          Chip(label: Text(p is Map ? (p['name'] ?? 'Utilisateur') : (p.toString()))),
                      ],
                    ),
                  SizedBox(height: 24),
                  AnimatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Inscription à l\'événement (mock)'), backgroundColor: Color(0xFF123B5C)),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPopularEvents() {
    final activities = _filteredActivities;
    if (activities.isEmpty) return SizedBox.shrink();
    final sorted = List.of(activities)..sort((a, b) => (b['participants']?.length ?? 0).compareTo(a['participants']?.length ?? 0));
    final popular = sorted.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: const Text('Popular events', style: TextStyle(color: Color(0xFF123B5C), fontWeight: FontWeight.w800, fontSize: 20)),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 308,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: popular.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) => _eventCard(popular[i], highlight: false, showPopular: true),
          ),
        ),
        SizedBox(height: 32),
      ],
    );
  }

  void _showPendingDialog(dynamic event) {
    showDialog(
      context: context,
      builder: (context) {
        final pending = event['pendingParticipants'] as List? ?? [];
        return AlertDialog(
          title: Text('Pending Requests'),
          content: pending.isEmpty
              ? Text('No pending requests.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: pending.map((p) {
                    final userId = p is String ? p : (p is Map ? p['_id'] : null);
                    final userName = p is Map && p['name'] != null ? p['name'] : 'Utilisateur';
                    return Row(
                      children: [
                        Expanded(child: Text(userName)),
                        IconButton(
                          icon: Icon(Icons.check, color: Colors.green),
                          tooltip: 'Accept',
                          onPressed: () async {
                            await ActivityService.acceptParticipant(event['_id'], userId);
                            Navigator.of(context).pop();
                            setState(() {});
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: Colors.red),
                          tooltip: 'Reject',
                          onPressed: () async {
                            await ActivityService.rejectParticipant(event['_id'], userId);
                            Navigator.of(context).pop();
                            setState(() {});
                          },
                        ),
                      ],
                    );
                  }).toList(),
                ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Close')),
          ],
        );
      },
    );
  }

  Widget _buildMyEventsTab() {
    return Container(
      height: 400,
      child: FutureBuilder<List<dynamic>>(
        future: fetchActivities(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          final now = DateTime.now();
          final eventsRaw = snapshot.data ?? [];
          // Montrer uniquement les événements à venir où je suis déjà participant
          final events = eventsRaw.where((e) {
            final dateStr = e['date']?.toString();
            final dt = dateStr != null ? DateTime.tryParse(dateStr) : null;
            if (dt != null && dt.isBefore(now)) return false;
            final participants = e['participants'] as List? ?? [];
            return participants.any((p) {
              if (p is String) return p == _userId;
              if (p is Map && p['_id'] != null) return p['_id'] == _userId;
              return false;
            });
          }).toList();
          if (events.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('No joined activities yet', style: TextStyle(color: Color(0xFF64748B))),
                  SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => CreateEventScreen()),
                      );
                    },
                    icon: Icon(Icons.add),
                    label: Text('Créer un événement'),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            itemCount: events.length,
            separatorBuilder: (_, __) => SizedBox(height: 16),
            itemBuilder: (context, index) {
              final event = events[index];
              final creatorId = event['creator'] is String
                  ? event['creator']
                  : (event['creator'] is Map && event['creator']['_id'] != null ? event['creator']['_id'] : null);
              final isCreator = creatorId == _userId;
              return GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EventDetailsScreen(event: event),
                    ),
                  );
                },
                child: _eventCard(event, highlight: true, showPopular: false, showPending: isCreator, fillWidth: true),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFavoritesSection() {
    return FutureBuilder<List<dynamic>>(
      future: UserService.getFavorites(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: const Text('Could not load saved activities', style: TextStyle(color: Color(0xFF64748B))));
        }
        final favorites = snapshot.data ?? [];
        if (favorites.isEmpty) {
          return Center(child: const Text('No saved activities yet', style: TextStyle(color: Color(0xFF64748B))));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: const Text('Saved for later', style: TextStyle(color: Color(0xFF123B5C), fontWeight: FontWeight.w800, fontSize: 20)),
            ),
            SizedBox(height: 12),
            SizedBox(
              height: 308,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: favorites.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, i) => _eventCard(favorites[i], highlight: false),
              ),
            ),
            SizedBox(height: 32),
          ],
        );
      },
    );
  }
}

class AnimatedButton extends StatefulWidget {
  final VoidCallback onPressed;
  const AnimatedButton({required this.onPressed, Key? key}) : super(key: key);
  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 120),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()..scale(_pressed ? 0.96 : 1.0),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          decoration: BoxDecoration(
            color: Color(0xFF123B5C),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [if (!_pressed) BoxShadow(color: Color(0xFF123B5C).withOpacity(0.2), blurRadius: 8, offset: Offset(0, 4))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_available, color: Colors.white),
              SizedBox(width: 8),
              Text('Join this event', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
} 