import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/message_service.dart';
import '../services/activity_service.dart';
import '../services/auth_service.dart';
import '../config.dart';
import 'activity_chat_screen.dart';
import 'dart:ui';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({Key? key}) : super(key: key);

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _loadConversations();
  }

  Future<void> _loadCurrentUser() async {
    final user = await AuthService.getUser();
    setState(() {
      _currentUserId = user?['_id']?.toString();
    });
  }

  Future<void> _loadConversations() async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      // Vérifier d'abord si l'utilisateur est connecté
      final isLoggedIn = await AuthService.isLoggedIn();
      if (!isLoggedIn) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Vous devez être connecté pour accéder aux conversations'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Obtenir toutes les activités où l'utilisateur est participant OU créateur
      final activities = await ActivityService.getAllActivities();
      final userActivities = activities.where((activity) {
        // Vérifier si l'utilisateur est participant
        final participants = activity['participants'] as List? ?? [];
        final isParticipant = participants.any((p) {
          if (p is String) return p == _currentUserId;
          if (p is Map && p['_id'] != null) return p['_id'] == _currentUserId;
          return false;
        });
        
        // Vérifier si l'utilisateur est créateur
        final creator = activity['creator'];
        final isCreator = (creator is String && creator == _currentUserId) ||
                         (creator is Map && creator['_id'] != null && creator['_id'] == _currentUserId);
        
        return isParticipant || isCreator;
      }).toList();

      // Obtenir les derniers messages pour chaque activité
      final conversations = <Map<String, dynamic>>[];
      
      for (final activity in userActivities) {
        try {
          final lastMessage = await MessageService.getLastMessage(activity['_id']);
          final unreadCount = await MessageService.getUnreadCount(activity['_id']);
          
          conversations.add({
            'activity': activity,
            'lastMessage': lastMessage,
            'unreadCount': unreadCount,
          });
        } catch (e) {
          // Si pas de messages, on ajoute quand même l'activité
          conversations.add({
            'activity': activity,
            'lastMessage': null,
            'unreadCount': 0,
          });
        }
      }

      // Trier par date du dernier message (plus récent en premier)
      conversations.sort((a, b) {
        final aDate = a['lastMessage']?['createdAt'];
        final bDate = b['lastMessage']?['createdAt'];
        
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        
        return DateTime.parse(bDate).compareTo(DateTime.parse(aDate));
      });

      setState(() {
        _conversations = conversations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      // Afficher un message d'erreur plus informatif
      String errorMessage = 'Erreur lors du chargement des conversations';
      if (e.toString().contains('Non authentifié')) {
        errorMessage = 'Vous devez être connecté pour accéder aux conversations';
      } else if (e.toString().contains('Cannot GET')) {
        errorMessage = 'Erreur de connexion au serveur';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatTime(String? dateString) {
    if (dateString == null) return '';
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return DateFormat('dd/MM/yyyy').format(date);
      } else if (difference.inHours > 0) {
        return 'Il y a ${difference.inHours}h';
      } else if (difference.inMinutes > 0) {
        return 'Il y a ${difference.inMinutes}min';
      } else {
        return 'À l\'instant';
      }
    } catch (e) {
      return '';
    }
  }

  String _getPreviewText(Map<String, dynamic>? lastMessage) {
    if (lastMessage == null) return 'Aucun message';
    return lastMessage['content'] ?? 'Message';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Color(0xFF6C63FF)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Conversations',
          style: TextStyle(
            color: Color(0xFF6C63FF),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Color(0xFF6C63FF)),
            onPressed: _loadConversations,
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
          ),
        ),
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: Colors.white))
            : _conversations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 100,
                          color: Colors.white.withOpacity(0.5),
                        ),
                        SizedBox(height: 24),
                        Text(
                          'Aucune conversation',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Rejoignez des événements pour commencer\nà discuter avec les participants !',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final conversation = _conversations[index];
                      final activity = conversation['activity'];
                      final lastMessage = conversation['lastMessage'];
                      final unreadCount = conversation['unreadCount'];
                      
                      return Container(
                        margin: EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.1),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ListTile(
                          contentPadding: EdgeInsets.all(16),
                          leading: Stack(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: LinearGradient(
                                    colors: [Color(0xFF6C63FF), Color(0xFFB993FF)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: activity['thumbnail'] != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          AppConfig.uploadsUrl + activity['thumbnail'],
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) =>
                                              Icon(Icons.event, color: Colors.white, size: 30),
                                        ),
                                      )
                                    : Icon(Icons.event, color: Colors.white, size: 30),
                              ),
                              if (unreadCount > 0)
                                Positioned(
                                  top: -2,
                                  right: -2,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Text(
                            activity['title'] ?? 'Événement sans titre',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: 4),
                              Text(
                                _getPreviewText(lastMessage),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 14,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 12,
                                    color: Colors.white.withOpacity(0.6),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    _formatTime(lastMessage?['createdAt']),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (lastMessage != null) ...[
                                    SizedBox(width: 8),
                                    Icon(
                                      Icons.person,
                                      size: 12,
                                      color: Colors.white.withOpacity(0.6),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      lastMessage['sender']?['name'] ?? 'Utilisateur',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.6),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.white.withOpacity(0.5),
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ActivityChatScreen(activity: activity),
                              ),
                            ).then((_) {
                              // Recharger les conversations après retour
                              _loadConversations();
                            });
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
} 