import 'package:flutter/material.dart';
import '../services/friendship_service.dart';
import '../services/socket_service.dart';
import '../screens/user_profile_screen.dart'; // Added import for UserProfileScreen
import '../widgets/planningo_app_bar.dart';
import 'dart:async'; // Pour StreamSubscription

class FriendshipScreen extends StatefulWidget {
  const FriendshipScreen({Key? key}) : super(key: key);

  @override
  State<FriendshipScreen> createState() => _FriendshipScreenState();
}

class _FriendshipScreenState extends State<FriendshipScreen> {
  List<dynamic> friends = [];
  List<dynamic> received = [];
  List<dynamic> sent = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { loading = true; error = null; });
    try {
      final friendsList = await FriendshipService.getFriends();
      final requests = await FriendshipService.getRequests();
      setState(() {
        friends = friendsList;
        received = requests['received'] ?? [];
        sent = requests['sent'] ?? [];
        loading = false;
      });
    } catch (e) {
      setState(() { error = e.toString(); loading = false; });
    }
  }

  Future<void> _respond(String friendshipId, String action) async {
    try {
      await FriendshipService.respondInvitation(friendshipId, action);
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _buildAvatar(dynamic user) {
    if (user['photo'] != null && user['photo'].toString().isNotEmpty) {
      return CircleAvatar(
        backgroundImage: NetworkImage(user['photo']),
        backgroundColor: Colors.grey[200],
      );
    }
    return CircleAvatar(
      backgroundColor: Colors.deepPurple,
      child: Icon(Icons.person, color: Colors.white),
    );
  }

  int _commonPrefs(dynamic user) {
    return user['preferences'] != null ? user['preferences'].length : 0;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
          ),
        ),
        child: Scaffold(
          appBar: const PlanningoAppBar(title: 'Amis & Invitations'),
          backgroundColor: Colors.transparent,
          body: loading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 3,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Chargement de vos amis...',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    ],
                  ),
                )
              : error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 64, color: Colors.white70),
                          SizedBox(height: 16),
                          Text(
                            'Erreur de chargement',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8),
                          Text(
                            error!,
                            style: TextStyle(color: Colors.white70, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _loadData,
                            icon: Icon(Icons.refresh),
                            label: Text('Réessayer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Color(0xFF6C63FF),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        // Header avec statistiques
                        Container(
                          margin: EdgeInsets.all(16),
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatCard('Amis', friends.length, Icons.people, Colors.green),
                              Container(width: 1, height: 40, color: Colors.white.withOpacity(0.3)),
                              _buildStatCard('Reçues', received.length, Icons.inbox, Colors.blue),
                              Container(width: 1, height: 40, color: Colors.white.withOpacity(0.3)),
                              _buildStatCard('Envoyées', sent.length, Icons.send, Colors.orange),
                            ],
                          ),
                        ),
                        // TabBar moderne
                        Container(
                          margin: EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TabBar(
                            indicator: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            labelColor: Colors.white,
                            unselectedLabelColor: Colors.white70,
                            labelStyle: TextStyle(fontWeight: FontWeight.bold),
                            unselectedLabelStyle: TextStyle(fontWeight: FontWeight.normal),
                            tabs: [
                              Tab(text: 'Mes amis (${friends.length})'),
                              Tab(text: 'Reçues (${received.length})'),
                              Tab(text: 'Envoyées (${sent.length})'),
                            ],
                          ),
                        ),
                        SizedBox(height: 16),
                        Expanded(
                          child: TabBarView(
                            children: [
                              // Onglet Mes amis
                              friends.isEmpty
                                  ? _buildEmptyState(
                                      'Aucun ami pour le moment',
                                      'Commencez à explorer et à envoyer des invitations pour vous faire de nouveaux amis !',
                                      Icons.people_outline,
                                    )
                                  : ListView.builder(
                                      padding: EdgeInsets.all(16),
                                      itemCount: friends.length,
                                      itemBuilder: (context, i) => UserCard(
                                        user: friends[i],
                                        commonPrefs: _commonPrefs(friends[i]),
                                        state: 'friend',
                                      ),
                                    ),
                              // Onglet Invitations reçues
                              received.isEmpty
                                  ? _buildEmptyState(
                                      'Aucune invitation reçue',
                                      'Vous n\'avez pas encore reçu d\'invitations d\'amitié.',
                                      Icons.inbox_outlined,
                                    )
                                  : ListView.builder(
                                      padding: EdgeInsets.all(16),
                                      itemCount: received.length,
                                      itemBuilder: (context, i) => UserCard(
                                        user: received[i]['from'],
                                        commonPrefs: received[i]['from']['preferences']?.length ?? 0,
                                        state: 'received',
                                        onAccept: () => _respond(received[i]['_id'], 'accepted'),
                                        onReject: () => _respond(received[i]['_id'], 'rejected'),
                                      ),
                                    ),
                              // Onglet Invitations envoyées
                              sent.isEmpty
                                  ? _buildEmptyState(
                                      'Aucune invitation envoyée',
                                      'Explorez la section Découvrir pour trouver de nouveaux amis et envoyer des invitations.',
                                      Icons.send_outlined,
                                    )
                                  : ListView.builder(
                                      padding: EdgeInsets.all(16),
                                      itemCount: sent.length,
                                      itemBuilder: (context, i) => UserCard(
                                        user: sent[i]['to'],
                                        commonPrefs: sent[i]['to']['preferences']?.length ?? 0,
                                        state: 'sent',
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, int count, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        SizedBox(height: 8),
        Text(
          count.toString(),
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.white24),
            SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Widget UserCard moderne
class UserCard extends StatefulWidget {
  final dynamic user;
  final int commonPrefs;
  final String state; // 'friend', 'received', 'sent'
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  
  const UserCard({
    required this.user, 
    required this.commonPrefs, 
    required this.state, 
    this.onAccept, 
    this.onReject, 
    Key? key
  }) : super(key: key);

  @override
  _UserCardState createState() => _UserCardState();
}

class _UserCardState extends State<UserCard> with WidgetsBindingObserver {
  bool _isOnline = false;
  StreamSubscription<Set<String>>? _onlineUsersSubscription;
  StreamSubscription<Map<String, dynamic>>? _userStatusSubscription;
  final SocketService _socketService = SocketService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initOnlineStatus();
  }

  @override
  void didUpdateWidget(UserCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user['_id'] != widget.user['_id']) {
      _initOnlineStatus();
    }
  }

  void _initOnlineStatus() {
    // Annuler les abonnements existants
    _onlineUsersSubscription?.cancel();
    _userStatusSubscription?.cancel();
    
    // Réinitialiser l'état
    _isOnline = false;

    // S'abonner aux mises à jour de la liste des utilisateurs en ligne
    _onlineUsersSubscription = _socketService.onlineUsersStream.listen((onlineUsers) {
      if (mounted) {
        setState(() {
          _isOnline = onlineUsers.contains(widget.user['_id']);
        });
      }
    });

    // S'abonner aux mises à jour de statut spécifiques à l'utilisateur
    _userStatusSubscription = _socketService.userStatusStream
        .where((status) => status['userId'] == widget.user['_id'])
        .listen((status) {
      if (mounted) {
        setState(() {
          _isOnline = status['status'] == 'online';
        });
      }
    });

    // Vérifier l'état initial
    _socketService.isUserOnline(widget.user['_id']).then((isOnline) {
      if (mounted) {
        setState(() {
          _isOnline = isOnline;
        });
      }
    });
  }

  @override
  void dispose() {
    _onlineUsersSubscription?.cancel();
    _userStatusSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Rafraîchir le statut lorsque l'application revient au premier plan
    if (state == AppLifecycleState.resumed) {
      _socketService.isUserOnline(widget.user['_id']).then((isOnline) {
        if (mounted) {
          setState(() {
            _isOnline = isOnline;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: InkWell(
        onTap: widget.state == 'friend'
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UserProfileScreen(
                      userId: widget.user['_id'],
                      userName: widget.user['name'] ?? 'Utilisateur',
                    ),
                  ),
                );
              }
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar avec indicateur en ligne
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: _getStateColor().withOpacity(0.5),
                        width: 2,
                      ),
                    ),
                    child: widget.user['photo'] != null && widget.user['photo'].toString().isNotEmpty
                        ? CircleAvatar(
                            backgroundImage: NetworkImage(widget.user['photo']),
                            radius: 28,
                            backgroundColor: Colors.grey[300],
                          )
                        : CircleAvatar(
                            backgroundColor: const Color(0xFF6C63FF),
                            radius: 28,
                            child: Text(
                              (widget.user['name'] ?? 'U').substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                  if (widget.state == 'friend')
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: _isOnline ? Colors.green : Colors.grey,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              // Informations utilisateur
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.user['name'] ?? 'Utilisateur sans nom',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (widget.state == 'friend')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _isOnline 
                                  ? Colors.green.withOpacity(0.2) 
                                  : Colors.grey.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _isOnline ? 'En ligne' : 'Hors ligne',
                              style: TextStyle(
                                color: _isOnline ? Colors.green : Colors.grey,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.user['email'] ?? '',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    if (widget.commonPrefs > 0)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.favorite, color: Colors.blue, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                    '${widget.commonPrefs} intérêt${widget.commonPrefs > 1 ? 's' : ''} commun${widget.commonPrefs > 1 ? 's' : ''}',
                                    style: const TextStyle(
                                    color: Colors.blue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              // Actions selon l'état
              _buildActionWidget(),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStateColor() {
    switch (widget.state) {
      case 'friend':
        return _isOnline ? Colors.green : Colors.grey;
      case 'received':
        return Colors.blue;
      case 'sent':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _buildActionWidget() {
    switch (widget.state) {
      case 'friend':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people, color: Colors.green, size: 16),
              const SizedBox(width: 4),
              Text(
                'Ami',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      case 'sent':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule, color: Colors.orange, size: 16),
              const SizedBox(width: 4),
              Text(
                'Envoyée',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      case 'received':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: IconButton(
                icon: Icon(Icons.check, color: Colors.green, size: 20),
                onPressed: widget.onAccept,
                tooltip: 'Accepter',
                padding: EdgeInsets.all(8),
                constraints: BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: IconButton(
                icon: Icon(Icons.close, color: Colors.red, size: 20),
                onPressed: widget.onReject,
                tooltip: 'Refuser',
                padding: EdgeInsets.all(8),
                constraints: BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
} 