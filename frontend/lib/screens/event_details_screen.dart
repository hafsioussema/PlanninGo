import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config.dart';
import '../services/auth_service.dart';
import '../screens/create_event_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:ui';
import '../services/activity_service.dart';
import 'activity_chat_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'user_profile_screen.dart';
import 'join_request_screen.dart';
import '../services/report_service.dart';
import '../widgets/catalyst_navigation.dart';

class EventDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> event;
  const EventDetailsScreen({Key? key, required this.event}) : super(key: key);

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  String? userId;
  bool isParticipant = false;
  bool isCreator = false;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  double? _avgRating;
  int _ratingCount = 0;
  bool _hasUserRated = false;
  List<dynamic> _ratings = const [];
  List<dynamic> _feedbacks = const [];

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadRatings() async {
    try {
      final String? activityId = widget.event['_id']?.toString();
      if (activityId == null) return;
      final list = await ActivityService.getRatings(activityId);
      if (!mounted) return;
      if (list.isEmpty) {
        setState(() { _avgRating = null; _ratingCount = 0; _ratings = const []; });
        return;
      }
      double sum = 0;
      for (final r in list) {
        final val = r['rating'] is num ? (r['rating'] as num).toDouble() : double.tryParse('${r['rating']}') ?? 0.0;
        sum += val;
      }
      final count = list.length;
      setState(() {
        _avgRating = sum / count;
        _ratingCount = count;
        _ratings = list;
        final String? uid = userId ?? widget.event['currentUserId']?.toString();
        _hasUserRated = list.any((r) => r['user'] is String ? r['user'] == uid : (r['user'] is Map ? r['user']['_id']?.toString() == uid : false));
      });
    } catch (_) {}
  }

  Future<void> _initUser() async {
    final user = await AuthService.getUser();
    setState(() {
      userId = user?['_id']?.toString();
      isCreator = widget.event['creator'] is Map && widget.event['creator']['_id']?.toString() == userId;
      isParticipant = (widget.event['participants'] as List?)?.any((p) {
        if (p is String) return p == userId;
        if (p is Map && p['_id'] != null) return p['_id'].toString() == userId;
        return false;
      }) ?? false;
    });
    await _loadRatings();
    await _loadFeedback();
  }

  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Event'),
        content: Text('Are you sure you want to delete this event?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final id = widget.event['_id'];
      await ActivityService.deleteActivity(id);
      if (mounted) {
        Navigator.of(context).pop('deleted:$id'); // Return the deleted id
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Event deleted')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error deleting event: ${e.toString()}'), 
          backgroundColor: Colors.red
        ));
      }
    }
  }

  void _submitEdit() {
    // TODO: Add save edit logic here
    // Example: print(_titleController.text);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Changes saved (mock)'), backgroundColor: Color(0xFF123B5C)),
    );
  }

  void _showRateDialog(Map<String, dynamic> event) {
    int selected = 0;
    final commentCtrl = TextEditingController();
    final rootContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Noter l\'événement'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final idx = i + 1;
                  return IconButton(
                    icon: Icon(
                      idx <= selected ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () => setStateDialog(() => selected = idx),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Commentaire (optionnel)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: selected == 0
                  ? null
                  : () async {
                      Navigator.pop(dialogContext);
                      try {
                        final String? activityId = event['_id']?.toString();
                        if (activityId == null) {
                          ScaffoldMessenger.of(rootContext).showSnackBar(
                            const SnackBar(content: Text('Événement invalide'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                      await ActivityService.rateEvent(
                          activityId: activityId,
                          rating: selected,
                          comment: commentCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(rootContext).showSnackBar(
                          const SnackBar(content: Text('Merci pour votre note !'), backgroundColor: Colors.green),
                        );
                      _hasUserRated = true;
                      await _loadRatings();
                      } catch (e) {
                        if (!mounted) return;
                        final msg = e.toString().replaceFirst('Exception: ', '');
                        ScaffoldMessenger.of(rootContext).showSnackBar(
                          SnackBar(content: Text(msg), backgroundColor: Colors.red),
                        );
                      }
                    },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadFeedback() async {
    try {
      final String? activityId = widget.event['_id']?.toString();
      if (activityId == null) return;
      final list = await ActivityService.getFeedback(activityId);
      if (!mounted) return;
      setState(() { _feedbacks = list; });
    } catch (_) {}
  }

  void _showFeedbackDialog(Map<String, dynamic> event) {
    final textCtrl = TextEditingController();
    List<XFile> picked = [];
    final picker = ImagePicker();
    final rootContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Publier un feedback'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: textCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Votre retour (optionnel)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...picked.map((x) => Stack(
                        alignment: Alignment.topRight,
                        children: [
                          FutureBuilder<Uint8List>(
                            future: x.readAsBytes(),
                            builder: (context, snapshot) {
                              if (snapshot.hasData) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    snapshot.data!,
                                    height: 64,
                                    width: 64,
                                    fit: BoxFit.cover,
                                  ),
                                );
                              }
                              return Container(
                                height: 64,
                                width: 64,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5F7F4),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () => setStateDialog(() { picked.remove(x); }),
                          )
                        ],
                      )),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final files = await picker.pickMultiImage(imageQuality: 85);
                        if (files.isNotEmpty) setStateDialog(() { picked.addAll(files); });
                      } catch (_) {}
                    },
                    icon: const Icon(Icons.photo),
                    label: const Text('Ajouter des photos'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  final String? activityId = event['_id']?.toString();
                  if (activityId == null) {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      const SnackBar(content: Text('Événement invalide'), backgroundColor: Colors.red),
                    );
                    return;
                  }
                  await ActivityService.addFeedback(
                    activityId: activityId,
                    text: textCtrl.text.trim().isEmpty ? null : textCtrl.text.trim(),
                    images: picked,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(rootContext).showSnackBar(
                    const SnackBar(content: Text('Feedback publié'), backgroundColor: Colors.green),
                  );
                  await _loadFeedback();
                } catch (e) {
                  if (!mounted) return;
                  final msg = e.toString().replaceFirst('Exception: ', '');
                  ScaffoldMessenger.of(rootContext).showSnackBar(
                    SnackBar(content: Text(msg), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text('Publier'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final imageUrl = AppConfig.eventImageUrl(event);
    final date = event['date'] != null ? DateTime.tryParse(event['date']) : null;
    final formattedDate = date != null
        ? "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}"
        : '';
    final location = event['location'] != null && event['location']['coordinates'] != null
        ? LatLng(event['location']['coordinates'][1], event['location']['coordinates'][0])
        : null;
    final creator = event['creator'] is Map ? event['creator'] : null;
    final participants = (event['participants'] as List?) ?? [];
    final userId = event['currentUserId'] ?? '';
    final isCreator = (event['creator'] is String && event['creator'] == userId) ||
                      (event['creator'] is Map && event['creator']['_id'] == userId);
    return Scaffold(
      appBar: AppBar(
        title: Text(event['title'] ?? 'Event details'),
        backgroundColor: Color(0xFF123B5C),
        actions: [
          CatalystNavigation.menuButton(color: Colors.white),
          if (isCreator)
            IconButton(
              icon: Icon(Icons.edit),
              onPressed: () async {
                final updatedEvent = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CreateEventScreen(event: event),
                  ),
                );
                if (updatedEvent != null) {
                  setState(() {
                    widget.event.clear();
                    widget.event.addAll(updatedEvent);
                  });
                  Navigator.of(context).pop(true); // To refresh the list
                }
              },
            ),
          if (isCreator)
            IconButton(
              icon: Icon(Icons.delete),
              onPressed: _deleteEvent,
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                child: Image.network(
                  imageUrl,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 220,
                    color: const Color(0xFFE8F7F4),
                    child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF0F766E), size: 48),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event['title'] ?? '',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF123B5C)),
                        ),
                      ),
                      if (event['category'] != null)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Color(0xFF0F9D8A).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            event['category'],
                            style: TextStyle(
                              color: Color(0xFF0F9D8A),
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      if (event['eventType'] != null)
                        Container(
                          margin: EdgeInsets.only(right: 8),
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: event['eventType'] == 'public' ? Colors.green[100] : Colors.red[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            event['eventType'] == 'public' ? 'Public' : 'Private',
                            style: TextStyle(
                              color: event['eventType'] == 'public' ? Colors.green[800] : Colors.red[800],
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      if (event['status'] != null)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            event['status'],
                            style: TextStyle(
                              color: Colors.blue[800],
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      if ((event['creator'] is String && event['creator'] == userId) || (event['creator'] is Map && event['creator']['_id'] == userId))
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Row(
                            children: [
                              Icon(Icons.star, color: Colors.amber, size: 18),
                              SizedBox(width: 4),
                              Text(
                                _ratingCount > 0 ?
                                  '${(_avgRating ?? 0).toStringAsFixed(1)} (${_ratingCount})' :
                                  'Aucune note',
                                style: TextStyle(color: Colors.black54, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 16),
                  // Liste des commentaires (visible pour le créateur)
                  if ((event['creator'] is String && event['creator'] == userId) || (event['creator'] is Map && event['creator']['_id'] == userId)) ...[
                    const SizedBox(height: 8),
                    const Text('Avis des participants', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    if (_ratings.isEmpty)
                      const Text('Aucun avis pour le moment', style: TextStyle(color: Colors.black54)),
                    ..._ratings
                        .where((r) => (r['comment']?.toString().trim().isNotEmpty ?? false))
                        .map((r) {
                          final user = r['user'];
                          final name = user is Map && user['name'] != null ? user['name'] : 'Participant';
                          final ratingVal = r['rating']?.toString() ?? '';
                          final comment = r['comment']?.toString() ?? '';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.comment, size: 16, color: Colors.black45),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('$name • $ratingVal/5', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 2),
                                      Text(comment),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        })
                        .toList(),
                    const SizedBox(height: 8),
                  ],
                  if (creator != null)
                    Row(
                      children: [
                        Icon(Icons.person, color: Color(0xFF0F9D8A)),
                        SizedBox(width: 8),
                        Text(
                          creator['name'] ?? '',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        ),
                        if (creator['email'] != null) ...[
                          SizedBox(width: 8),
                          Text('(${creator['email']})', style: TextStyle(color: Colors.black54, fontSize: 14)),
                        ]
                      ],
                    ),
                  SizedBox(height: 16),
                  if (formattedDate.isNotEmpty)
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 20, color: Color(0xFF0F9D8A)),
                        SizedBox(width: 8),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            color: Color(0xFF0F9D8A),
                            fontWeight: FontWeight.w500,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  if (event['city'] != null && event['city'].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Row(
                        children: [
                          Icon(Icons.location_on, size: 20, color: Color(0xFF0F9D8A)),
                          SizedBox(width: 8),
                          Text(
                            event['city'],
                            style: TextStyle(fontSize: 16, color: Color(0xFF0F9D8A)),
                          ),
                        ],
                      ),
                    ),
                  if (location != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: SizedBox(
                        height: 180,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: location,
                            initialZoom: 13,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                              subdomains: const ['a', 'b', 'c'],
                              userAgentPackageName: 'com.example.frontend',
                              errorTileCallback: (tile, err, stack) {},
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  width: 60.0,
                                  height: 60.0,
                                  point: location,
                                  child: Icon(Icons.location_on, color: Colors.red, size: 40),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  SizedBox(height: 24),
                  // Feedbacks section (visible for everyone); creator sees all; participants can post after event
                  const Text('Feedbacks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF123B5C))),
                  const SizedBox(height: 8),
                  if (_feedbacks.isEmpty)
                    const Text('Aucun feedback pour le moment', style: TextStyle(color: Colors.black54)),
                  ..._feedbacks.map((f) {
                    final u = f['user'];
                    final name = u is Map && u['name'] != null ? u['name'] : 'Utilisateur';
                    final text = f['text']?.toString() ?? '';
                    final images = (f['images'] as List?) ?? [];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(text)),
                          if (images.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: images.map<Widget>((img) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      AppConfig.resolveMediaUrl(img)!,
                                      height: 64,
                                      width: 64,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: const Color(0xFFE8F7F4),
                                        width: 64,
                                        height: 64,
                                        child: const Icon(
                                          Icons.image_not_supported_outlined,
                                          color: Color(0xFF0F766E),
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                  // Seuls les participants peuvent publier un feedback, et uniquement après l'événement
                  if (isParticipant && ((event['status']?.toString() == 'completed') || (date != null && date.isBefore(DateTime.now()))))
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _showFeedbackDialog(event),
                          icon: const Icon(Icons.add_a_photo),
                          label: const Text('Publier un feedback'),
                        ),
                      ),
                    ),
                  SizedBox(height: 16),
                  Text(
                    event['description'] ?? '',
                    style: TextStyle(fontSize: 17, color: Colors.black87),
                  ),
                  SizedBox(height: 24),
                  if (event['price'] != null && event['price'].toString().isNotEmpty)
                    Row(
                      children: [
                        Icon(Icons.attach_money, size: 20, color: Color(0xFF0F9D8A)),
                        SizedBox(width: 8),
                        Text(
                          '${event['price']} ${event['currency'] ?? ''}',
                          style: TextStyle(fontSize: 16, color: Color(0xFF0F9D8A)),
                        ),
                      ],
                    ),
                  SizedBox(height: 24),
                  // Participants
                  if (event['participants'] != null && (event['participants'] as List).isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        const Text('Participants', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF123B5C))),
                        const SizedBox(height: 8),
                        ...((event['participants'] as List).map((p) {
                          final userName = p is Map && p['name'] != null ? p['name'] : 'User';
                          final userId = p is String ? p : (p is Map ? p['_id'] : null);
                          return Card(
                            margin: EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundImage: p is Map && p['photo'] != null
                                    ? NetworkImage('${AppConfig.apiBaseUrl}${p['photo']}')
                                    : null,
                                child: p is Map && p['photo'] == null
                                    ? Text(userName[0].toUpperCase())
                                    : null,
                              ),
                              title: Text(userName),
                              subtitle: Text('Click to view profile'),
                              trailing: Icon(Icons.arrow_forward_ios, size: 16),
                              onTap: () {
                                if (userId != null) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => UserProfileScreen(
                                        userId: userId,
                                        userName: userName,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          );
                        }).toList()),
                        Text('${(event['participants'] as List).length} participant(s)', style: TextStyle(color: Colors.black54)),
                      ],
                    ),
                  
                  // Action Buttons
                  Padding(
                    padding: const EdgeInsets.only(top: 24.0),
                    child: Column(
                      children: [
                        // Chat Button (only for participants)
                        if (isParticipant || isCreator)
                          Container(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ActivityChatScreen(activity: event),
                                  ),
                                );
                              },
                              icon: Icon(Icons.chat_bubble_outline),
                              label: Text('Chat with participants'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF0F9D8A),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 16),
                                elevation: 4,
                              ),
                            ),
                          ),
                        
                        // Join Request Button (for non-participants)
                        if (!isParticipant && !isCreator)
                          Container(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => JoinRequestScreen(activity: event),
                                  ),
                                );
                              },
                              icon: Icon(Icons.person_add),
                              label: Text('Request to Join'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF123B5C),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 16),
                                elevation: 4,
                              ),
                            ),
                          ),

                        // Report Event Creator (for non-creators)
                        if (!isCreator)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(top: 12),
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final TextEditingController reasonCtrl = TextEditingController();
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Signaler le créateur'),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text('Expliquez la raison de votre signalement.'),
                                        const SizedBox(height: 8),
                                        TextField(
                                          controller: reasonCtrl,
                                          maxLines: 3,
                                          decoration: const InputDecoration(
                                            hintText: 'Raison du signalement',
                                            border: OutlineInputBorder(),
                                          ),
                                        ),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Signaler')),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  try {
                                    final String? creatorId = (event['creator'] is String)
                                        ? event['creator']
                                        : (event['creator'] is Map ? event['creator']['_id']?.toString() : null);
                                    final String? activityId = event['_id']?.toString();
                                    if (creatorId == null || activityId == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Créateur ou événement invalide'), backgroundColor: Colors.red));
                                      return;
                                    }
                                    await ReportService.createUserReport(
                                      targetUserId: creatorId,
                                      reason: reasonCtrl.text.trim().isEmpty ? 'report' : reasonCtrl.text.trim(),
                                      reportedContent: activityId,
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signalement envoyé'), backgroundColor: Colors.orange));
                                  } catch (e) {
                                    if (!mounted) return;
                                    final msg = e.toString().contains('409')
                                        ? 'Vous avez déjà signalé ce créateur pour cet événement'
                                        : e.toString().replaceFirst('Exception: ', '');
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
                                  }
                                }
                              },
                              icon: const Icon(Icons.report, color: Colors.red),
                              label: const Text('Signaler le créateur'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.redAccent),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Pending Requests (for creator)
                  if (isCreator)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        const Text('Pending Requests', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF123B5C))),
                        const SizedBox(height: 8),
                        if ((event['pendingParticipants'] as List?)?.isEmpty != false)
                          const Text('No pending requests.', style: TextStyle(color: Colors.black54)),
                        ...((event['pendingParticipants'] as List? ?? []).map((p) {
                          final userId = p is String ? p : (p is Map ? p['_id'] : null);
                          final userName = p is Map && p['name'] != null ? p['name'] : 'User';
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundImage: p is Map && p['photo'] != null
                                    ? NetworkImage('${AppConfig.apiBaseUrl}${p['photo']}')
                                    : null,
                                child: p is Map && p['photo'] == null
                                    ? Text(userName[0].toUpperCase())
                                    : Icon(Icons.person_outline, color: Colors.orange),
                              ),
                              title: Text(userName),
                              subtitle: Text('Click to view profile'),
                              onTap: () {
                                if (userId != null) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => UserProfileScreen(
                                        userId: userId,
                                        userName: userName,
                                      ),
                                    ),
                                  );
                                }
                              },
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.check, color: Colors.green),
                                    tooltip: 'Accept',
                                    onPressed: () async {
                                      await ActivityService.acceptParticipant(event['_id'], userId);
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Participant accepted'), backgroundColor: Colors.green));
                                      setState(() {});
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, color: Colors.red),
                                    tooltip: 'Reject',
                                    onPressed: () async {
                                      await ActivityService.rejectParticipant(event['_id'], userId);
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request denied'), backgroundColor: Colors.red));
                                      setState(() {});
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList()),
                      ],
                    ),
                  SizedBox(height: 24),
                  // Rate event button: only for participants and when event is completed or date is past
                  if (isParticipant && ((event['status']?.toString() == 'completed') || (date != null && date.isBefore(DateTime.now()))))
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (_hasUserRated) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vous avez déjà noté cet événement')));
                              return;
                            }
                            // Vérifier si l'utilisateur a déjà noté
                            try {
                              final list = await ActivityService.getRatings(event['_id']);
                              final String? uid = userId ?? event['currentUserId']?.toString();
                              final already = list.any((r) => r['user'] is String ? r['user'] == uid : (r['user'] is Map ? r['user']['_id']?.toString() == uid : false));
                              if (already) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vous avez déjà noté cet événement')));
                                setState(() { _hasUserRated = true; });
                                return;
                              }
                            } catch (_) {}
                            _showRateDialog(event);
                          },
                          icon: const Icon(Icons.star, color: Colors.white),
                          label: const Text('Noter l\'événement'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber[700],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildEditForm(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF123B5C), Color(0xFF0F9D8A), Color(0xFF65DCC8)],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Card(
            color: Colors.white.withOpacity(0.18),
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Title',
                      labelStyle: TextStyle(color: Color(0xFF0F9D8A)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.7),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      prefixIcon: Icon(Icons.title, color: Color(0xFF0F9D8A)),
                    ),
                    style: TextStyle(color: Color(0xFF123B5C)),
                  ),
                  SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _submitEdit,
                    child: Text('Save Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF0F9D8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 4,
                      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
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
} 