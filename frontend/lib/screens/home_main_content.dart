import 'package:flutter/material.dart';
import '../services/activity_service.dart';

class HomeMainContent extends StatefulWidget {
  const HomeMainContent({Key? key}) : super(key: key);

  @override
  State<HomeMainContent> createState() => _HomeMainContentState();
}

class _HomeMainContentState extends State<HomeMainContent> {
  late Future<List<dynamic>> _activitiesFuture;

  @override
  void initState() {
    super.initState();
    _activitiesFuture = ActivityService.getAllActivities();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildSearchBar(context),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Text('Interesting events', style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            _buildEventsCarousel(),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Text('Recently announced events', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white70, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            _buildEventsList(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundImage: NetworkImage('https://randomuser.me/api/portraits/men/32.jpg'),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Good morning', style: TextStyle(color: Colors.white70, fontSize: 16)),
                Row(
                  children: [
                    Text('Ousema Hafsi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                    const SizedBox(width: 6),
                    Text('👋', style: TextStyle(fontSize: 20)),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.location_on, color: Colors.white70, size: 18),
                    const SizedBox(width: 4),
                    Text('Tunis', style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
            ),
            child: IconButton(
              icon: Icon(Icons.notifications, color: Colors.white),
              onPressed: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
        ),
        child: TextField(
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search, color: Colors.white70),
            contentPadding: EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildEventsCarousel() {
    return SizedBox(
      height: 220,
      child: FutureBuilder<List<dynamic>>(
        future: _activitiesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: Colors.white));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}', style: TextStyle(color: Colors.white)));
          }
          final activities = snapshot.data ?? [];
          if (activities.isEmpty) {
            return Center(child: Text('Aucun événement', style: TextStyle(color: Colors.white70)));
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: activities.length > 5 ? 5 : activities.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) {
              final event = activities[i];
              return _eventCard(event, highlight: true);
            },
          );
        },
      ),
    );
  }

  Widget _buildEventsList() {
    return SizedBox(
      height: 180,
      child: FutureBuilder<List<dynamic>>(
        future: _activitiesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: Colors.white));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}', style: TextStyle(color: Colors.white)));
          }
          final activities = snapshot.data ?? [];
          if (activities.isEmpty) {
            return Center(child: Text('Aucun événement', style: TextStyle(color: Colors.white70)));
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: activities.length > 10 ? 10 : activities.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) {
              final event = activities[activities.length - 1 - i];
              return _eventCard(event, highlight: false);
            },
          );
        },
      ),
    );
  }

  Widget _eventCard(dynamic event, {bool highlight = false}) {
    final date = event['date'] != null ? DateTime.tryParse(event['date']) : null;
    return Container(
      width: highlight ? 320 : 220,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6))],
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Image de fond (placeholder stylé)
            Container(
              height: highlight ? 140 : 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFFB993FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: event['image'] != null
                  ? Image.network(event['image'], fit: BoxFit.cover, width: double.infinity)
                  : Icon(Icons.event, color: Colors.white24, size: 60),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: highlight ? Colors.deepPurple : Colors.deepPurple.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(event['category'] ?? 'Event', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(event['title'] ?? 'No title', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: highlight ? 20 : 16)),
                    const SizedBox(height: 4),
                    if (date != null)
                      Row(
                        children: [
                          Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                          const SizedBox(width: 4),
                          Text('${date.day}/${date.month}/${date.year}', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.place, color: Colors.white70, size: 16),
                        const SizedBox(width: 4),
                        Text(event['location'] ?? 'Lieu inconnu', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.people, color: Colors.white70, size: 16),
                        const SizedBox(width: 4),
                        Text('${event['participants'] != null ? (event['participants'] as List).length : 0} participants', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        Spacer(),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: highlight ? Colors.deepPurple : Colors.white,
                            foregroundColor: highlight ? Colors.white : Colors.deepPurple,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          ),
                          onPressed: () {},
                          child: Text('Join'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 