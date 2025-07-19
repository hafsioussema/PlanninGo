import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config.dart';
import '../services/auth_service.dart';
import '../screens/create_event_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:ui';
import '../services/activity_service.dart';
import 'activity_chat_screen.dart';
import 'user_profile_screen.dart';
import 'join_request_screen.dart';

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
  }

  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer l\'événement'),
        content: Text('Es-tu sûr de vouloir supprimer cet événement ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Supprimer', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;

    final id = widget.event['_id'];
    final url = '${AppConfig.eventsApiUrl}/$id';
    final response = await http.delete(Uri.parse(url));
    if (response.statusCode == 200 || response.statusCode == 204) {
      if (mounted) {
        Navigator.of(context).pop('deleted:$id'); // On retourne l'id supprimé
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Événement supprimé')));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur lors de la suppression'), backgroundColor: Colors.red));
    }
  }

  void _submitEdit() {
    // TODO: Ajoute la logique de sauvegarde de l'édition ici
    // Exemple: print(_titleController.text);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Modification enregistrée (mock)'), backgroundColor: Colors.deepPurple),
    );
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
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
        backgroundColor: Color(0xFF2E2B5F),
        actions: [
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
                  Navigator.of(context).pop(true); // Pour rafraîchir la liste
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
            if (event['thumbnail'] != null)
              ClipRRect(
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                child: Image.network(
                  AppConfig.uploadsUrl + (event['thumbnail'] ?? ''),
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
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
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF2E2B5F)),
                        ),
                      ),
                      if (event['category'] != null)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Color(0xFF6C63FF).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            event['category'],
                            style: TextStyle(
                              color: Color(0xFF6C63FF),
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
                            event['eventType'] == 'public' ? 'Public' : 'Privé',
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
                    ],
                  ),
                  SizedBox(height: 16),
                  if (creator != null)
                    Row(
                      children: [
                        Icon(Icons.person, color: Color(0xFF6C63FF)),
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
                        Icon(Icons.calendar_today, size: 20, color: Color(0xFF6C63FF)),
                        SizedBox(width: 8),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            color: Color(0xFF6C63FF),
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
                          Icon(Icons.location_on, size: 20, color: Color(0xFF6C63FF)),
                          SizedBox(width: 8),
                          Text(
                            event['city'],
                            style: TextStyle(fontSize: 16, color: Color(0xFF6C63FF)),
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
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.frontend',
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
                  Text(
                    event['description'] ?? '',
                    style: TextStyle(fontSize: 17, color: Colors.black87),
                  ),
                  SizedBox(height: 24),
                  if (event['price'] != null && event['price'].toString().isNotEmpty)
                    Row(
                      children: [
                        Icon(Icons.attach_money, size: 20, color: Color(0xFF6C63FF)),
                        SizedBox(width: 8),
                        Text(
                          '${event['price']} ${event['currency'] ?? ''}',
                          style: TextStyle(fontSize: 16, color: Color(0xFF6C63FF)),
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
                        const Text('Participants', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF2E2B5F))),
                        const SizedBox(height: 8),
                        ...((event['participants'] as List).map((p) {
                          final userName = p is Map && p['name'] != null ? p['name'] : 'Utilisateur';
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
                              subtitle: Text('Cliquez pour voir le profil'),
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
                  
                  // Boutons d'action
                  Padding(
                    padding: const EdgeInsets.only(top: 24.0),
                    child: Column(
                      children: [
                        // Bouton Chat (seulement pour les participants)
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
                              label: Text('Discuter avec les participants'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF6C63FF),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 16),
                                elevation: 4,
                              ),
                            ),
                          ),
                        
                        // Bouton Demande de participation (pour les non-participants)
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
                              label: Text('Demander à participer'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF2E2B5F),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 16),
                                elevation: 4,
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
                        const Text('Pending Requests', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.deepPurple)),
                        const SizedBox(height: 8),
                        if ((event['pendingParticipants'] as List?)?.isEmpty != false)
                          const Text('Aucune demande en attente.', style: TextStyle(color: Colors.black54)),
                        ...((event['pendingParticipants'] as List? ?? []).map((p) {
                          final userId = p is String ? p : (p is Map ? p['_id'] : null);
                          final userName = p is Map && p['name'] != null ? p['name'] : 'Utilisateur';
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
                              subtitle: Text('Cliquez pour voir le profil'),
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
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Participant accepté'), backgroundColor: Colors.green));
                                      setState(() {});
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, color: Colors.red),
                                    tooltip: 'Reject',
                                    onPressed: () async {
                                      await ActivityService.rejectParticipant(event['_id'], userId);
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demande refusée'), backgroundColor: Colors.red));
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
          colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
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
                      labelText: 'Titre',
                      labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.7),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      prefixIcon: Icon(Icons.title, color: Color(0xFF6C63FF)),
                    ),
                    style: TextStyle(color: Colors.deepPurple),
                  ),
                  SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _submitEdit,
                    child: Text('Enregistrer les modifications'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF6C63FF),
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