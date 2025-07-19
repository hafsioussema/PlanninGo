import 'package:flutter/material.dart';
import 'dart:ui';
import 'users_map_screen.dart';
import 'user_list_screen.dart';
import 'admin_events_screen.dart';
import 'admin_stats_screen.dart';
import 'admin_reports_screen.dart';
import 'profile_screen.dart';
import '../services/report_service.dart';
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
                      onPressed: () {
                        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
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
                      icon: Icons.people,
                      label: 'Manage Users',
                      color: Colors.deepPurple,
                      size: cardSize,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => UserListScreen()),
                        );
                      },
                    ),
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