import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../widgets/event_card_with_share.dart';
import '../widgets/planningo_app_bar.dart';
import '../services/auth_service.dart';
import '../config.dart';

class ShareDemoScreen extends StatefulWidget {
  const ShareDemoScreen({Key? key}) : super(key: key);

  @override
  _ShareDemoScreenState createState() => _ShareDemoScreenState();
}

class _ShareDemoScreenState extends State<ShareDemoScreen> {
  List<Map<String, dynamic>> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    try {
      final user = await AuthService.getUser();
      if (user != null) {
        final response = await http.get(Uri.parse('${AppConfig.eventsApiUrl}'));
        if (response.statusCode == 200) {
          final allEvents = jsonDecode(response.body) as List;
          final userId = user['_id']?.toString();
          
          setState(() {
            _events = allEvents.where((event) {
              final creator = event['creator'];
              final participants = List.from(event['participants'] ?? []);
              
              final isCreator = (creator is String && creator == userId) ||
                              (creator is Map && creator['_id']?.toString() == userId);
                              
              final isParticipant = participants.any((p) => 
                (p is String && p == userId) || 
                (p is Map && p['_id']?.toString() == userId)
              );
              
              return isCreator || isParticipant;
            }).map((e) => Map<String, dynamic>.from(e)).toList();
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error loading events: $e');
      setState(() => _isLoading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
        ),
      ),
      child: Scaffold(
        appBar: const PlanningoAppBar(title: 'Event Sharing'),
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // Informative header
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.share, color: Colors.white, size: 32),
                    const SizedBox(height: 8),
                    const Text(
                      'Share your events!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Click the share icon (📤) in the top right corner of each event to share it on your social networks.',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _loadEvents,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Refresh List'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.1),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              
              // List of events with sharing
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _events.isEmpty
                        ? const Center(
                            child: Text(
                              'No events to display',
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadEvents,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _events.length,
                              itemBuilder: (context, index) {
                                final event = _events[index];
                                return EventCardWithShare(
                                  event: event,
                                  userId: event['creator'] is String 
                                      ? event['creator'] 
                                      : event['creator']?['_id']?.toString() ?? '',
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Event details: ${event['title']}'),
                                        backgroundColor: Colors.blue,
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
