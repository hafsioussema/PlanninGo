import 'package:flutter/material.dart';
import '../services/report_service.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({Key? key}) : super(key: key);

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  late Future<List<dynamic>> _reportsFuture;
  List<dynamic> _allReports = [];
  List<dynamic> _filteredReports = [];
  String _search = '';
  String _statusFilter = 'all';
  final List<String> _statusOptions = ['all', 'new', 'resolved'];

  @override
  void initState() {
    super.initState();
    _refreshReports();
  }

  void _refreshReports() {
    setState(() {
      _reportsFuture = ReportService.getAllReports();
    });
    _reportsFuture.then((reports) {
      setState(() {
        _allReports = reports;
        _applyFilters();
      });
    });
  }

  void _applyFilters() {
    setState(() {
      _filteredReports = _allReports.where((report) {
        final matchesStatus = _statusFilter == 'all' ||
          (report['status'] == null && _statusFilter == 'new') ||
          (report['status']?.toLowerCase() == _statusFilter);
        final matchesSearch = _search.isEmpty ||
          (report['reason']?.toString().toLowerCase().contains(_search.toLowerCase()) ?? false) ||
          (report['user']?.toString().toLowerCase().contains(_search.toLowerCase()) ?? false);
        return matchesStatus && matchesSearch;
      }).toList();
    });
  }

  // delete disabled (moderation only)

  Future<void> _approve(String id) async {
    await ReportService.approveReport(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signalement approuvé'), backgroundColor: Colors.green));
    _refreshReports();
  }

  Future<void> _reject(String id) async {
    await ReportService.rejectReport(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signalement rejeté'), backgroundColor: Colors.orange));
    _refreshReports();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: FutureBuilder<List<dynamic>>(
        future: _reportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          // Filters and search
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search by reason or user',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          isDense: true,
                        ),
                        onChanged: (v) {
                          _search = v;
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<String>(
                      value: _statusFilter,
                      items: _statusOptions.map((s) => DropdownMenuItem(value: s, child: Text(s[0].toUpperCase() + s.substring(1)))).toList(),
                      onChanged: (v) {
                        setState(() {
                          _statusFilter = v!;
                          _applyFilters();
                        });
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _filteredReports.isEmpty
                  ? const Center(child: Text('No reports found.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredReports.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final report = _filteredReports[i];
                        final status = (report['status'] ?? 'pending').toString().toLowerCase();
                        final statusColor = status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange;
                        return Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: ListTile(
                            leading: const Icon(Icons.report, color: Colors.red),
                            title: Text(report['reason']?.toString() ?? 'Report', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('User: ${report['user'] ?? '-'}'),
                                Text('Date: ${report['date'] ?? '-'}'),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                     status == 'approved' ? 'Approved' : status == 'rejected' ? 'Rejected' : 'Pending',
                                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (status == 'pending') ...[
                                  IconButton(
                                    icon: const Icon(Icons.check_circle, color: Colors.green),
                                    tooltip: 'Approuver',
                                    onPressed: () => _approve(report['_id']),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.cancel, color: Colors.red),
                                    tooltip: 'Rejeter',
                                    onPressed: () => _reject(report['_id']),
                                  ),
                                ],
                                // Delete action removed (no direct deletion in moderation flow)
                              ],
                            ),
                          ),
                        );
                      },
                    ),
              ),
            ],
          );
        },
      ),
    );
  }
} 