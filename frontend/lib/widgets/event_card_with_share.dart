import 'package:flutter/material.dart';
import '../utils/share_event_utils.dart';

class EventCardWithShare extends StatelessWidget {
  final Map<String, dynamic> event;
  final VoidCallback? onTap;
  final String userId;

  const EventCardWithShare({
    Key? key,
    required this.event,
    required this.userId,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Formater la date
    final eventDate = event['date'] != null ? DateTime.tryParse(event['date']) : null;
    final formattedDate = eventDate != null ? '${eventDate.day}/${eventDate.month}/${eventDate.year}' : 'Date non définie';

    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: Colors.white.withOpacity(0.12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titre avec bouton de partage
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      event['title'] ?? '',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ShareEventUtils.shareButton(
                    event: event,
                    context: context,
                    iconColor: Colors.white70,
                    iconSize: 20,
                  ),
                ],
              ),
              SizedBox(height: 6),
              
              // Date et lieu
              Row(
                children: [
                  Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                  SizedBox(width: 4),
                  Text(
                    formattedDate,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  SizedBox(width: 12),
                  Icon(Icons.place, color: Colors.white70, size: 16),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      event['city'] ?? '',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              
              // Participants
              Row(
                children: [
                  Icon(Icons.people, color: Colors.white70, size: 16),
                  SizedBox(width: 4),
                  Text(
                    '${event['participants'] != null ? (event['participants'] as List).length : 0} participants',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
              
              // Description (si disponible)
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
  }
}
