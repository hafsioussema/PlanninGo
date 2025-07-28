import 'package:flutter/material.dart';
import '../services/activity_service.dart';
import '../services/auth_service.dart';
import '../widgets/planningo_app_bar.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({Key? key}) : super(key: key);

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  late Future<List<Map<String, dynamic>>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _requestsFuture = fetchAllRequestsForMe();
  }

  Future<List<Map<String, dynamic>>> fetchAllRequestsForMe() async {
    final user = await AuthService.getUser();
    final userId = user?['_id']?.toString();
    if (userId == null) return [];
    final activities = await ActivityService.getAllActivities();
    final allRequests = <Map<String, dynamic>>[];
    for (var event in activities) {
      final requests = event['requests'] as List? ?? [];
      for (var req in requests) {
        final userObj = req['user'];
        if ((userObj is String && userObj == userId) ||
            (userObj is Map && userObj['_id']?.toString() == userId)) {
          allRequests.add({
            'eventTitle': event['title'],
            'status': req['status'],
            'date': req['date'],
            'creatorName': event['creator'] is Map ? event['creator']['name'] : '',
            'creatorEmail': event['creator'] is Map ? event['creator']['email'] : '',
          });
        }
      }
    }
    return allRequests;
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
        appBar: const PlanningoAppBar(title: 'Mes Demandes'),
        backgroundColor: Colors.transparent,
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _requestsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.white70),
                    SizedBox(height: 16),
                    Text(
                      'Erreur lors du chargement',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }
            final requests = snapshot.data ?? [];
            if (requests.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined, size: 120, color: Colors.white24),
                    SizedBox(height: 24),
                    Text(
                      'Aucune demande',
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Vous n\'avez envoyé aucune demande\npour participer à des événements.',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, i) {
                final req = requests[i];
                Color badgeColor;
                String badgeText;
                IconData statusIcon;
                
                switch (req['status']) {
                  case 'accepted':
                    badgeColor = Colors.green;
                    badgeText = 'Acceptée';
                    statusIcon = Icons.check_circle;
                    break;
                  case 'rejected':
                    badgeColor = Colors.red;
                    badgeText = 'Refusée';
                    statusIcon = Icons.cancel;
                    break;
                  default:
                    badgeColor = Colors.orange;
                    badgeText = 'En attente';
                    statusIcon = Icons.access_time;
                }
                
                final requestDate = req['date'] != null 
                    ? DateTime.parse(req['date']).toLocal()
                    : null;
                final formattedDate = requestDate != null 
                    ? '${requestDate.day}/${requestDate.month}/${requestDate.year}'
                    : 'Date inconnue';
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header avec titre et statut
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                req['eventTitle'] ?? 'Événement sans titre',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(statusIcon, color: Colors.white, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    badgeText,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        // Informations de la demande
                        Row(
                          children: [
                            Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              'Envoyée le $formattedDate',
                              style: const TextStyle(color: Colors.white70, fontSize: 14),
                            ),
                          ],
                        ),
                        
                        if (req['creatorName'] != null && req['creatorName'].toString().isNotEmpty)
                          const SizedBox(height: 8),
                        if (req['creatorName'] != null && req['creatorName'].toString().isNotEmpty)
                          Row(
                            children: [
                              Icon(Icons.person, color: Colors.white70, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                'Organisateur: ${req['creatorName']}',
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                            ],
                          ),
                        
                        if (req['creatorEmail'] != null && req['creatorEmail'].toString().isNotEmpty)
                          const SizedBox(height: 8),
                        if (req['creatorEmail'] != null && req['creatorEmail'].toString().isNotEmpty)
                          Row(
                            children: [
                              Icon(Icons.email, color: Colors.white70, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  req['creatorEmail'],
                                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
} 