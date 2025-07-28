import 'package:flutter/material.dart';
import 'dart:ui';
import 'users_map_screen.dart';
import 'user_list_screen.dart';
import 'admin_events_screen.dart';
import 'admin_stats_screen.dart';
import 'admin_reports_screen.dart';
import 'profile_screen.dart';
import '../services/report_service.dart';
import '../services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({Key? key}) : super(key: key);

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  String? adminName;
  String? adminAvatar;
  int reportsCount = 0;
  List<dynamic> latestReports = [];
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Offset _menuButtonPosition = Offset(20, 20); // Position initiale du bouton menu

  @override
  void initState() {
    super.initState();
    _loadAdminInfo();
    _loadReports();
  }

  Future<void> _loadAdminInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    if (userData != null) {
      final user = jsonDecode(userData);
      setState(() {
        adminName = user['name'] ?? 'Admin';
        adminAvatar = user['photo'];
      });
    }
  }

  Future<void> _loadReports() async {
    try {
      final reports = await ReportService.getAllReports();
      setState(() {
        reportsCount = reports.length;
        latestReports = reports.take(3).toList();
      });
    } catch (_) {}
  }

  void _showCreateAdminDialog(BuildContext context) async {
    final result = await showDialog(
      context: context,
      builder: (context) => CreateAdminDialog(),
    );
    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin created successfully!'), backgroundColor: Colors.deepPurple),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double cardSize = MediaQuery.of(context).size.width / 2.3;
    return Scaffold(
      // key: _scaffoldKey, (plus besoin de clé de drawer)
      backgroundColor: const Color(0xFFF6F6F9),

      body: Stack(
        children: [
          // Header dégradé
          Container(
            height: 180,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6C63FF), Color(0xFFB993FF)],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // Header avec avatar, nom, logout
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.white.withOpacity(0.7),
                      backgroundImage: adminAvatar != null ? NetworkImage(adminAvatar!) : null,
                      child: adminAvatar == null ? const Icon(Icons.person, size: 36, color: Color(0xFF6C63FF)) : null,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Welcome,', style: TextStyle(fontSize: 16, color: Colors.white70)),
                          Text(adminName ?? 'Admin', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      tooltip: 'Logout',
                      onPressed: () async {
                        await AuthService.logout();
                        if (mounted) {
                          Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                // Grid glassmorphism responsive
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                  childAspectRatio: 1,
                  children: [
                    GlassCard(
                      icon: Icons.map_outlined,
                      label: 'Users Map',
                      color: Colors.blue,
                      size: cardSize,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => UsersMapScreen()),
                        );
                      },
                    ),
                    GlassCard(
                      icon: Icons.admin_panel_settings,
                      label: 'Create Admin',
                      color: Colors.orange,
                      size: cardSize,
                      onTap: () => _showCreateAdminDialog(context),
                    ),
                    GlassCard(
                      icon: Icons.event,
                      label: 'Manage Events',
                      color: Colors.green,
                      size: cardSize,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => AdminEventsScreen()),
                        );
                      },
                    ),
                    GlassCard(
                      icon: Icons.bar_chart,
                      label: 'Statistics',
                      color: Colors.purple,
                      size: cardSize,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => AdminStatsScreen()),
                        );
                      },
                    ),
                    GlassCard(
                      icon: Icons.report,
                      label: 'Reports',
                      color: Colors.red,
                      size: cardSize,
                      badge: reportsCount,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => AdminReportsScreen()),
                        ).then((_) => _loadReports());
                      },
                    ),
                    GlassCard(
                      icon: Icons.account_circle,
                      label: 'Profile',
                      color: Colors.teal,
                      size: cardSize,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => ProfileScreen()),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                // Section "À traiter" (derniers reports)
                if (latestReports.isNotEmpty) ...[
                  const Text('Latest Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  ...latestReports.map((report) => Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: const Icon(Icons.report, color: Colors.red),
                      title: Text(report['reason']?.toString() ?? 'Report', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('User: \\${report['user'] ?? '-'}\nDate: \\${report['date'] ?? '-'}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        tooltip: 'Mark as resolved',
                        onPressed: () async {
                          await ReportService.markAsResolved(report['_id']);
                          _loadReports();
                        },
                      ),
                    ),
                  )),
                ],
              ],
            ),
          ),
          // Menu button draggable avec position personnalisable
          Positioned(
            top: _menuButtonPosition.dy,
            left: _menuButtonPosition.dx,
            child: SafeArea(
              child: Draggable(
                feedback: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.8),
                        Colors.white.withOpacity(0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(
                      Icons.menu_rounded,
                      color: Color(0xFF6C63FF),
                      size: 22,
                    ),
                  ),
                ),
                childWhenDragging: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.4),
                        Colors.white.withOpacity(0.3),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(
                      Icons.menu_rounded,
                      color: Color(0xFF6C63FF).withOpacity(0.5),
                      size: 22,
                    ),
                  ),
                ),
                onDragEnd: (details) {
                  setState(() {
                    // Contraindre la position dans les limites de l'écran
                    final screenSize = MediaQuery.of(context).size;
                    final buttonSize = 50.0; // Taille approximative du bouton
                    
                    double newX = details.offset.dx;
                    double newY = details.offset.dy;
                    
                    // Limites horizontales
                    if (newX < 0) newX = 0;
                    if (newX > screenSize.width - buttonSize) newX = screenSize.width - buttonSize;
                    
                    // Limites verticales (en tenant compte de la SafeArea)
                    if (newY < 0) newY = 0;
                    if (newY > screenSize.height - buttonSize - 100) newY = screenSize.height - buttonSize - 100;
                    
                    _menuButtonPosition = Offset(newX, newY);
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.95),
                        Colors.white.withOpacity(0.85),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      onLongPress: () {
                        // Feedback haptique pour indiquer que le bouton peut être déplacé
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Maintenez et glissez pour déplacer le bouton menu'),
                            duration: Duration(seconds: 2),
                            backgroundColor: Color(0xFF6C63FF),
                          ),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Icon(
                          Icons.menu_rounded,
                          color: Color(0xFF6C63FF),
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final double size;
  final VoidCallback onTap;
  final int? badge;

  const GlassCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.size,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: color.withOpacity(0.12), blurRadius: 16, offset: Offset(0, 8))],
                border: Border.all(color: color.withOpacity(0.18)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 48, color: color),
                      const SizedBox(height: 16),
                      Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (badge != null && badge! > 0)
          Positioned(
            right: 18,
            top: 18,
            child: CircleAvatar(
              radius: 12,
              backgroundColor: Colors.red,
              child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }
} 