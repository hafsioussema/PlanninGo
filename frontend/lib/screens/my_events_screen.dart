import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'create_event_screen.dart';
import '../config.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'event_details_screen.dart';
import 'dart:ui';
import '../widgets/planningo_app_bar.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/event_card_with_share.dart';
import '../services/activity_service.dart';

class MyEventsScreen extends StatefulWidget {
  final String userId; // To be passed during navigation
  const MyEventsScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _refreshKey = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<List<dynamic>> fetchMyActivities() async {
    final response = await http.get(Uri.parse(AppConfig.eventsApiUrl));
    if (response.statusCode == 200) {
      final all = jsonDecode(response.body) as List;
      print('userId: \\${widget.userId}');
      print('all events: \\${all}');
      // Filtrer par créateur (id ou objet)
      final filtered = all.where((event) {
        final creator = event['creator'];
        final match = (creator is String && creator == widget.userId) ||
                      (creator is Map && creator['_id']?.toString() == widget.userId.toString());
        if (match) print('event kept: \\${event}');
        return match;
      }).toList();
      return filtered;
    } else {
      throw Exception('Error loading events');
    }
  }

  Future<List<dynamic>> fetchJoinedActivities() async {
    final response = await http.get(Uri.parse(AppConfig.eventsApiUrl));
    if (response.statusCode == 200) {
      final all = jsonDecode(response.body) as List;
      final joined = all.where((event) {
        final participants = event['participants'] as List? ?? [];
        return participants.any((p) {
          if (p is String) return p == widget.userId;
          if (p is Map && p['_id'] != null) return p['_id'].toString() == widget.userId.toString();
          return false;
        });
      }).toList();
      return joined;
    } else {
      throw Exception('Error loading events');
    }
  }

  Future<List<dynamic>> fetchUpcomingActivities() async {
    final response = await http.get(Uri.parse(AppConfig.eventsApiUrl));
    if (response.statusCode == 200) {
      final all = jsonDecode(response.body) as List;
      final now = DateTime.now();
      final upcoming = all.where((event) {
        final eventDate = event['date'] != null ? DateTime.tryParse(event['date']) : null;
        if (eventDate == null) return false;
        return eventDate.isAfter(now);
      }).toList();
      // Trier par date (plus proche en premier)
      upcoming.sort((a, b) {
        final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime.now();
        final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime.now();
        return dateA.compareTo(dateB);
      });
      return upcoming;
    } else {
      throw Exception('Error loading events');
    }
  }

  void _goToCreateEvent() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CreateEventScreen()),
    );
    if (result != null) {
      setState(() {
        _refreshKey++;
      });
    }
  }

  void _shareEvent(Map<String, dynamic> event) async {
    try {
      // Format the date
      String formattedDate = 'Date not specified';
      if (event['date'] != null) {
        final eventDate = DateTime.tryParse(event['date']);
        if (eventDate != null) {
          formattedDate = '${eventDate.day}/${eventDate.month}/${eventDate.year} at ${eventDate.hour}:${eventDate.minute.toString().padLeft(2, '0')}';
        }
      }

      // Create the share text
      final String shareText = '''
Join me for this amazing event!

Date: ${event['title'] ?? 'Event'}
Date: ${formattedDate}
Location: ${event['city'] ?? 'Location to be confirmed'}
Participants: ${event['participants'] != null ? (event['participants'] as List).length : 0} participants already registered

${event['description'] != null && event['description'].toString().isNotEmpty ? 'Description: ${event['description']}\n\n' : ''}
Come join us! 

#Catalyst #Event #Community''';

      // Share the event
      await Share.share(
        shareText,
        subject: 'Join me for ${event['title'] ?? 'Event'}!',
      );

      // Visual feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Event shared successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // Error handling
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
          appBar: const CatalystAppBar(title: 'Your plans'),
          backgroundColor: const Color(0xFFF4F7FA),
          floatingActionButton: FloatingActionButton(
            onPressed: _goToCreateEvent,
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF0F9D8A),
            child: Icon(Icons.add, size: 28),
            elevation: 8,
            tooltip: 'Create an experience',
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF123B5C), Color(0xFF0F766E), Color(0xFF65DCC8)],
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MAKE IT HAPPEN',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.72),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Your next experience starts here',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Host a plan, meet people, and keep track of what you join.',
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.24)),
                        ),
                        child: const Icon(Icons.explore_rounded, color: Colors.white, size: 26),
                      ),
                    ],
                  ),
                ),
                // Your own activities, joined plans, and completed experiences.
                // TabBar for filters
              Container(
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  labelStyle: TextStyle(fontWeight: FontWeight.bold),
                  unselectedLabelStyle: TextStyle(fontWeight: FontWeight.normal),
                  tabs: [
                    Tab(text: 'Hosting'),
                    Tab(text: 'Joined'),
                    Tab(text: 'Past'),
                  ],
                ),
              ),
              // TabBarView for content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
              FutureBuilder<List<dynamic>>(
                key: ValueKey(_refreshKey),
                future: fetchMyActivities(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: \\${snapshot.error}', style: TextStyle(color: Colors.white70)));
                  }
                  final events = snapshot.data ?? [];
                  if (events.isEmpty) {
                    return _buildEmptyEvents();
                  }
                  return ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final imageUrl = AppConfig.eventImageUrl(event);
                      final imageUrl = AppConfig.eventImageUrl(event);
                      final date = event['date'] != null
                          ? DateTime.tryParse(event['date'])
                          : null;
                      final formattedDate = date != null
                          ? "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}"
                          : '';
                      final isNew = date != null && DateTime.now().difference(date).inDays < 3;
                      return GestureDetector(
                        onTap: () async {
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EventDetailsScreen(event: {
                                ...event,
                                'currentUserId': widget.userId,
                              }),
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              _refreshKey++;
                            });
                          }
                        },
                        child: Container(
                          margin: EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 12,
                                offset: Offset(0, 6),
                              ),
                            ],
                            border: Border.all(color: Colors.white.withOpacity(0.08)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Image + badge
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                    child: imageUrl != null
                                        ? Image.network(
                                            imageUrl,
                                            height: 120,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              height: 120,
                                              width: double.infinity,
                                              color: const Color(0xFFE8F7F4),
                                              child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF0F766E), size: 36),
                                            ),
                                          )
                                        : Container(
                                            height: 120,
                                            color: Colors.white24,
                                            child: Icon(Icons.event, color: Colors.white54, size: 60),
                                          ),
                                  ),
                                  if (isNew)
                                    Positioned(
                                      top: 12,
                                      left: 12,
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.orange,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text('New', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    ),
                                  if (event['category'] != null)
                                    Positioned(
                                      top: 12,
                                      right: 12,
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Color(0xFF0F9D8A),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(event['category'], style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(event['title'] ?? '', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                    SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                                        SizedBox(width: 4),
                                        Text(formattedDate, style: TextStyle(color: Colors.white70, fontSize: 13)),
                                        SizedBox(width: 12),
                                        Icon(Icons.place, color: Colors.white70, size: 16),
                                        SizedBox(width: 4),
                                        Text(event['city'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                      ],
                                    ),
                                    SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(Icons.people, color: Colors.white70, size: 16),
                                        SizedBox(width: 4),
                                        Text('${event['participants'] != null ? (event['participants'] as List).length : 0} participants', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                      ],
                                    ),
                                    if (event['description'] != null && event['description'].toString().isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text(
                                          event['description'],
                                          style: TextStyle(fontSize: 15, color: Colors.white70),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              // Participations: uniquement mes événements rejoints et à venir
              FutureBuilder<List<dynamic>>(
                key: ValueKey(_refreshKey),
                future: fetchJoinedActivities(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: \\${snapshot.error}', style: TextStyle(color: Colors.white70)));
                  }
                  final now = DateTime.now();
                  final joined = snapshot.data ?? [];
                  final events = joined.where((e) {
                    final dateStr = e['date']?.toString();
                    final dt = dateStr != null ? DateTime.tryParse(dateStr) : null;
                    return dt != null && dt.isAfter(now);
                  }).toList();
                                     if (events.isEmpty) {
                     return Center(
                       child: Column(
                         mainAxisAlignment: MainAxisAlignment.center,
                         children: [
                           Icon(Icons.event_busy, size: 96, color: Colors.white54),
                           SizedBox(height: 24),
                           Text(
                             "No upcoming events at the moment.\nUpcoming events will appear here.",
                             textAlign: TextAlign.center,
                             style: TextStyle(fontSize: 18, color: Colors.white70),
                           ),
                         ],
                       ),
                     );
                   }
                                      return ListView.builder(
                     padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                     itemCount: events.length,
                     itemBuilder: (context, index) {
                       final event = events[index];
                       final date = event['date'] != null
                           ? DateTime.tryParse(event['date'])
                           : null;
                       final formattedDate = date != null
                           ? "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}"
                           : '';
                       final isNew = date != null && DateTime.now().difference(date).inDays < 3;
                       final daysUntil = date != null ? date.difference(DateTime.now()).inDays : 0;
                       return GestureDetector(
                         onTap: () async {
                           final result = await Navigator.of(context).push(
                             MaterialPageRoute(
                               builder: (_) => EventDetailsScreen(event: {
                                 ...event,
                                 'currentUserId': widget.userId,
                               }),
                             ),
                           );
                           if (result != null) {
                             setState(() {
                               _refreshKey++;
                             });
                           }
                         },
                         child: Container(
                           margin: EdgeInsets.only(bottom: 16),
                           decoration: BoxDecoration(
                             color: Colors.white.withOpacity(0.12),
                             borderRadius: BorderRadius.circular(16),
                             border: Border.all(color: Colors.white.withOpacity(0.1)),
                             boxShadow: [
                               BoxShadow(
                                 color: Colors.black.withOpacity(0.1),
                                 blurRadius: 8,
                                 offset: Offset(0, 4),
                               ),
                             ],
                           ),
                           child: Column(
                             children: [
                               // Image + badge
                               Stack(
                                 children: [
                                   ClipRRect(
                                     borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                     child: imageUrl != null
                                         ? Image.network(
                                             imageUrl,
                                             height: 120,
                                             width: double.infinity,
                                             fit: BoxFit.cover,
                                             errorBuilder: (_, __, ___) => Container(
                                               height: 120,
                                               width: double.infinity,
                                               color: const Color(0xFFE8F7F4),
                                               child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF0F766E), size: 36),
                                             ),
                                           )
                                         : Container(
                                             height: 120,
                                             decoration: BoxDecoration(
                                               gradient: LinearGradient(
                                                 colors: [Color(0xFF0F9D8A), Color(0xFF65DCC8)],
                                                 begin: Alignment.topLeft,
                                                 end: Alignment.bottomRight,
                                               ),
                                             ),
                                             child: Icon(Icons.event, color: Colors.white54, size: 60),
                                           ),
                                   ),
                                   if (isNew)
                                     Positioned(
                                       top: 12,
                                       left: 12,
                                       child: Container(
                                         padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                         decoration: BoxDecoration(
                                           color: Colors.orange,
                                           borderRadius: BorderRadius.circular(12),
                                         ),
                                         child: Text('New', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                       ),
                                     ),
                                   if (daysUntil <= 7)
                                     Positioned(
                                       top: 12,
                                       right: 12,
                                       child: Container(
                                         padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                         decoration: BoxDecoration(
                                           color: Colors.red,
                                           borderRadius: BorderRadius.circular(12),
                                         ),
                                         child: Text('${daysUntil == 0 ? 'Aujourd\'hui' : 'Dans $daysUntil jours'}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                       ),
                                     ),
                                   if (event['category'] != null)
                                     Positioned(
                                       bottom: 12,
                                       left: 12,
                                       child: Container(
                                         padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                         decoration: BoxDecoration(
                                           color: Color(0xFF0F9D8A),
                                           borderRadius: BorderRadius.circular(12),
                                         ),
                                         child: Text(event['category'], style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                       ),
                                     ),
                                 ],
                               ),
                               Padding(
                                 padding: const EdgeInsets.all(16.0),
                                 child: Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                     Text(event['title'] ?? '', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                     SizedBox(height: 6),
                                     Row(
                                       children: [
                                         Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                                         SizedBox(width: 4),
                                         Text(formattedDate, style: TextStyle(color: Colors.white70, fontSize: 13)),
                                         SizedBox(width: 12),
                                         Icon(Icons.place, color: Colors.white70, size: 16),
                                         SizedBox(width: 4),
                                         Text(event['city'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                       ],
                                     ),
                                     SizedBox(height: 8),
                                     Row(
                                       children: [
                                         Icon(Icons.people, color: Colors.white70, size: 16),
                                         SizedBox(width: 4),
                                         Text('${event['participants'] != null ? (event['participants'] as List).length : 0} participants', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                         Spacer(),
                                         Icon(Icons.schedule, color: Colors.white70, size: 16),
                                         SizedBox(width: 4),
                                         Text('${date != null ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}' : ''}', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                       ],
                                     ),
                                     if (event['description'] != null && event['description'].toString().isNotEmpty)
                                       Padding(
                                         padding: const EdgeInsets.only(top: 8.0),
                                         child: Text(
                                           event['description'],
                                           style: TextStyle(fontSize: 15, color: Colors.white70),
                                           maxLines: 2,
                                           overflow: TextOverflow.ellipsis,
                                         ),
                                       ),
                                   ],
                                 ),
                               ),
                             ],
                           ),
                         ),
                       );
                     },
                   );
                },
              ),
              // Finished: uniquement mes événements rejoints passés
              FutureBuilder<List<dynamic>>(
                key: ValueKey(_refreshKey),
                future: fetchJoinedActivities(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: \\${snapshot.error}', style: TextStyle(color: Colors.white70)));
                  }
                  final now = DateTime.now();
                  final joined = snapshot.data ?? [];
                  final events = joined.where((e) {
                    final dateStr = e['date']?.toString();
                    final dt = dateStr != null ? DateTime.tryParse(dateStr) : null;
                    return dt != null && dt.isBefore(now);
                  }).toList();
                  if (events.isEmpty) {
                    return Center(child: Text('Joined events', style: TextStyle(color: Colors.white70)));
                  }
                  return ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final date = event['date'] != null
                          ? DateTime.tryParse(event['date'])
                          : null;
                      final formattedDate = date != null
                          ? "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}"
                          : '';
                      final isNew = date != null && DateTime.now().difference(date).inDays < 3;
                      return GestureDetector(
                        onTap: () async {
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EventDetailsScreen(event: {
                                ...event,
                                'currentUserId': widget.userId,
                              }),
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              _refreshKey++;
                            });
                          }
                        },
                        child: Card(
                          color: Colors.white.withOpacity(0.12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(event['title'] ?? '', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text(formattedDate, style: TextStyle(color: Colors.white70, fontSize: 13)),
                                    SizedBox(width: 12),
                                    Icon(Icons.place, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text(event['city'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.people, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text('${event['participants'] != null ? (event['participants'] as List).length : 0} participants', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                if (event['description'] != null && event['description'].toString().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      event['description'],
                                      style: TextStyle(fontSize: 15, color: Colors.white70),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      // Vérifier si déjà noté, sinon ouvrir détails
                                      try {
                                        final list = await ActivityService.getRatings(event['_id']);
                                        final already = list.any((r) => r['user'] is String ? r['user'] == widget.userId : (r['user'] is Map ? r['user']['_id']?.toString() == widget.userId.toString() : false));
                                        if (already) {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vous avez déjà noté cet événement')));
                                          return;
                                        }
                                      } catch (_) {}
                                      final result = await Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => EventDetailsScreen(event: {
                                            ...event,
                                            'currentUserId': widget.userId,
                                          }),
                                        ),
                                      );
                                      if (result != null) {
                                        setState(() { _refreshKey++; });
                                      }
                                    },
                                    icon: const Icon(Icons.star, color: Colors.amber),
                                    label: const Text('Noter l\'événement'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.amber,
                                      side: const BorderSide(color: Colors.amber),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              // Deuxième onglet : Participations
              FutureBuilder<List<dynamic>>(
                key: ValueKey(_refreshKey),
                future: fetchJoinedActivities(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Erreur : ${snapshot.error}', style: TextStyle(color: Colors.white70)));
                  }
                  final events = snapshot.data ?? [];
                  if (events.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_busy, size: 120, color: Colors.white24),
                          SizedBox(height: 24),
                          Text(
                            "You are not participating in any events at the moment.",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: Colors.white70),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final eventDate = event['date'] != null ? DateTime.tryParse(event['date']) : null;
                      final formattedDate = eventDate != null ? '${eventDate.day}/${eventDate.month}/${eventDate.year}' : 'Date not set';
                      return GestureDetector(
                        onTap: () async {
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EventDetailsScreen(event: {
                                ...event,
                                'currentUserId': widget.userId,
                              }),
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              _refreshKey++;
                            });
                          }
                        },
                        child: Card(
                          color: Colors.white.withOpacity(0.12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(event['title'] ?? '', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text(formattedDate, style: TextStyle(color: Colors.white70, fontSize: 13)),
                                    SizedBox(width: 12),
                                    Icon(Icons.place, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text(event['city'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.people, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text('${event['participants'] != null ? (event['participants'] as List).length : 0} participants', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                if (event['description'] != null && event['description'].toString().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      event['description'],
                                      style: TextStyle(fontSize: 15, color: Colors.white70),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              // Troisième onglet : À venir
              FutureBuilder<List<dynamic>>(
                key: ValueKey(_refreshKey),
                future: fetchUpcomingActivities(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Erreur : ${snapshot.error}', style: TextStyle(color: Colors.white70)));
                  }
                  final events = snapshot.data ?? [];
                  if (events.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_busy, size: 120, color: Colors.white24),
                          SizedBox(height: 24),
                          Text(
                            "Aucun événement à venir pour le moment.",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: Colors.white70),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final eventDate = event['date'] != null ? DateTime.tryParse(event['date']) : null;
                      final formattedDate = eventDate != null ? '${eventDate.day}/${eventDate.month}/${eventDate.year}' : 'Date not set';
                      return GestureDetector(
                        onTap: () async {
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EventDetailsScreen(event: {
                                ...event,
                                'currentUserId': widget.userId,
                              }),
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              _refreshKey++;
                            });
                          }
                        },
                        child: Card(
                          color: Colors.white.withOpacity(0.12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(event['title'] ?? '', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text(formattedDate, style: TextStyle(color: Colors.white70, fontSize: 13)),
                                    SizedBox(width: 12),
                                    Icon(Icons.place, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text(event['city'] ?? '', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.people, color: Colors.white70, size: 16),
                                    SizedBox(width: 4),
                                    Text('${event['participants'] != null ? (event['participants'] as List).length : 0} participants', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                if (event['description'] != null && event['description'].toString().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      event['description'],
                                      style: TextStyle(fontSize: 15, color: Colors.white70),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
                ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _buildEmptyEvents() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 120, color: Colors.white24),
          SizedBox(height: 24),
          Text(
            "No plans yet. Create your first experience and invite people who share your interests.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: Colors.white, height: 1.5),
          ),
        ],
      ),
    );
  }
} 