import 'package:flutter/material.dart';
import '../services/activity_service.dart';
import '../services/user_service.dart';
import 'user_profile_screen.dart';
import '../config.dart';

class JoinRequestScreen extends StatefulWidget {
  final Map<String, dynamic> activity;

  const JoinRequestScreen({
    Key? key,
    required this.activity,
  }) : super(key: key);

  @override
  _JoinRequestScreenState createState() => _JoinRequestScreenState();
}

class _JoinRequestScreenState extends State<JoinRequestScreen> {
  final TextEditingController _messageController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendJoinRequest() async {
    if (_messageController.text.trim().isEmpty) {
      setState(() {
        _error = 'Veuillez ajouter un message à votre demande';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await ActivityService.joinActivity(
        widget.activity['_id'],
        _messageController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Demande de participation envoyée !'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final creator = activity['creator'] is Map ? activity['creator'] : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('Demande de participation'),
        backgroundColor: Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Informations sur l'activité
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activité',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2B5F),
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      activity['title'] ?? 'Sans titre',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6C63FF),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      activity['description'] ?? 'Aucune description',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    SizedBox(height: 8),
                    if (activity['category'] != null)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Color(0xFF6C63FF).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          activity['category'],
                          style: TextStyle(
                            color: Color(0xFF6C63FF),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Profil du créateur
            if (creator != null)
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Créateur de l\'activité',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E2B5F),
                        ),
                      ),
                      SizedBox(height: 12),
                      ListTile(
                        leading: CircleAvatar(
                          radius: 25,
                          backgroundImage: creator['photo'] != null
                              ? NetworkImage('${AppConfig.apiBaseUrl}${creator['photo']}')
                              : null,
                          child: creator['photo'] == null
                              ? Text(
                                  (creator['name'] as String).substring(0, 1).toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6C63FF),
                                  ),
                                )
                              : null,
                        ),
                        title: Text(
                          creator['name'] ?? 'Utilisateur',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Cliquez pour voir le profil complet'),
                        trailing: Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => UserProfileScreen(
                                userId: creator['_id'],
                                userName: creator['name'] ?? 'Utilisateur',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            
            SizedBox(height: 16),
            
            // Message de demande
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Message de demande',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2B5F),
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _messageController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Présentez-vous et expliquez pourquoi vous souhaitez rejoindre cette activité...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Color(0xFF6C63FF), width: 2),
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Ce message sera visible par le créateur de l\'activité',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 24),
            
            // Bouton d'envoi
            Container(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _sendJoinRequest,
                child: _isLoading
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Envoi en cours...'),
                        ],
                      )
                    : Text('Envoyer la demande'),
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
            
            if (_error != null) ...[
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
} 