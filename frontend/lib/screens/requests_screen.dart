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
    return Scaffold(
      appBar: const PlanningoAppBar(title: 'Demandes'),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _requestsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          final requests = snapshot.data ?? [];
          if (requests.isEmpty) {
            return const Center(child: Text('Aucune demande trouvée'));
          }
          return ListView.separated(
            itemCount: requests.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, i) {
              final req = requests[i];
              Color badgeColor;
              String badgeText;
              switch (req['status']) {
                case 'accepted':
                  badgeColor = Colors.green;
                  badgeText = 'Acceptée';
                  break;
                case 'rejected':
                  badgeColor = Colors.red;
                  badgeText = 'Refusée';
                  break;
                default:
                  badgeColor = Colors.orange;
                  badgeText = 'En attente';
              }
              return ListTile(
                title: Text(req['eventTitle'] ?? ''),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Envoyée le : '
                        '${req['date'] != null ? DateTime.parse(req['date']).toLocal().toString().split(' ')[0] : ''}'),
                    if (req['creatorName'] != null && req['creatorName'].toString().isNotEmpty)
                      Text('Créateur : ${req['creatorName']}'),
                    if (req['creatorEmail'] != null && req['creatorEmail'].toString().isNotEmpty)
                      Text('Email : ${req['creatorEmail']}', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(badgeText, style: const TextStyle(color: Colors.white)),
                ),
              );
            },
          );
        },
      ),
    );
  }
} 