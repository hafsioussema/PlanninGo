import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class ShareEventUtils {
  /// Partage un événement sur les réseaux sociaux
  static Future<void> shareEvent(BuildContext context, Map<String, dynamic> event) async {
    try {
      // Formater la date
      String formattedDate = 'Date non spécifiée';
      if (event['date'] != null) {
        final eventDate = DateTime.tryParse(event['date']);
        if (eventDate != null) {
          formattedDate = '${eventDate.day}/${eventDate.month}/${eventDate.year} à ${eventDate.hour}:${eventDate.minute.toString().padLeft(2, '0')}';
        }
      }

      // Créer le texte de partage
      final String shareText = '''
🎉 Rejoignez-moi pour cet événement incroyable !

📅 ${event['title'] ?? 'Événement'}
🗓️ ${formattedDate}
📍 ${event['city'] ?? 'Lieu à confirmer'}
👥 ${event['participants'] != null ? (event['participants'] as List).length : 0} participants déjà inscrits

${event['description'] != null && event['description'].toString().isNotEmpty ? '📝 ${event['description']}\n\n' : ''}Venez nombreux ! 🚀

#Planningo #Event #Community''';

      // Partager l'événement
      await Share.share(
        shareText,
        subject: '🎉 ${event['title'] ?? 'Événement'} - Rejoignez-nous !',
      );

      // Feedback visuel
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Événement partagé avec succès !'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Gestion d'erreur
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Widget bouton de partage réutilisable
  static Widget shareButton({
    required Map<String, dynamic> event,
    required BuildContext context,
    Color? iconColor,
    double? iconSize,
    String? tooltip,
  }) {
    return IconButton(
      icon: Icon(
        Icons.share,
        color: iconColor ?? Colors.white70,
        size: iconSize ?? 20,
      ),
      onPressed: () => shareEvent(context, event),
      tooltip: tooltip ?? 'Partager cet événement',
      splashRadius: 20,
      padding: EdgeInsets.all(4),
      constraints: BoxConstraints(minWidth: 32, minHeight: 32),
    );
  }
}
