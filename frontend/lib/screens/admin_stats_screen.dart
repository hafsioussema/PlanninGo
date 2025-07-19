import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/statistic_service.dart';
import 'dart:math';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({Key? key}) : super(key: key);

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  late Future<Map<String, dynamic>> _summaryFuture;
  String _selectedPeriod = '12 months';
  final List<String> _periods = ['12 months', '6 months', 'This year'];
  List<Map<String, dynamic>> _eventsEvolution = [];
  bool _loadingEvolution = true;

  // Mock data for bar chart (replace with backend data if available)
  List<Map<String, dynamic>> get _mockEventsEvolution {
    final now = DateTime.now();
    return List.generate(12, (i) {
      final month = DateTime(now.year, now.month - 11 + i, 1);
      return {
        'month': '${month.year}-${month.month.toString().padLeft(2, '0')}',
        'count': Random().nextInt(20) + 5,
      };
    });
  }

  @override
  void initState() {
    super.initState();
    _summaryFuture = StatisticService.getSummaryStatistics();
    _loadEventsEvolution();
  }

  Future<void> _loadEventsEvolution() async {
    setState(() { _loadingEvolution = true; });
    try {
      final data = await StatisticService.getEventsEvolution();
      setState(() {
        _eventsEvolution = List<Map<String, dynamic>>.from(data);
        _loadingEvolution = false;
      });
    } catch (_) {
      // fallback mock
      setState(() {
        _eventsEvolution = _mockEventsEvolution;
        _loadingEvolution = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _summaryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: \\${snapshot.error}'));
          }
          final stats = snapshot.data;
          if (stats == null) {
            return const Center(child: Text('No statistics found.'));
          }
          final eventsByCategory = stats['eventsByCategory'] as Map<String, dynamic>? ?? {};
          // KPI cards
          final kpis = [
            _KpiCard(
              icon: Icons.people,
              label: 'Users',
              value: stats['users']?.toString() ?? '-',
              color: Colors.deepPurple,
            ),
            _KpiCard(
              icon: Icons.event,
              label: 'Events',
              value: stats['events']?.toString() ?? '-',
              color: Colors.green,
            ),
            _KpiCard(
              icon: Icons.report,
              label: 'Reports',
              value: stats['reports']?.toString() ?? '-',
              color: Colors.red,
            ),
          ];
          // Bar chart data
          final barData = _eventsEvolution.isNotEmpty ? _eventsEvolution : _mockEventsEvolution;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // KPI cards
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: kpis,
              ),
              const SizedBox(height: 32),
              // Filtres dynamiques
              Row(
                children: [
                  const Text('Period:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 12),
                  DropdownButton<String>(
                    value: _selectedPeriod,
                    items: _periods.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedPeriod = v!;
                        // Ici, tu pourrais recharger les stats selon la période
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Bar chart évolution événements
              const Text('Events Evolution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (_loadingEvolution)
                const Center(child: CircularProgressIndicator())
              else
                SizedBox(
                  height: 220,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: (barData.map((e) => e['count'] as int).reduce(max) + 5).toDouble(),
                      barTouchData: BarTouchData(enabled: true),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= barData.length) return const SizedBox();
                              final label = barData[idx]['month'].toString().substring(5); // MM
                              return Text(label, style: const TextStyle(fontSize: 10));
                            },
                          ),
                        ),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: [
                        for (int i = 0; i < barData.length; i++)
                          BarChartGroupData(x: i, barRods: [
                            BarChartRodData(
                              toY: (barData[i]['count'] as int).toDouble(),
                              color: Colors.deepPurple,
                              width: 16,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ])
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 32),
              // Pie chart amélioré
              if (eventsByCategory.isNotEmpty) ...[
                const Text('Events by Category', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      sections: eventsByCategory.entries.map((e) {
                        final idx = eventsByCategory.keys.toList().indexOf(e.key);
                        final colors = [Colors.blue, Colors.orange, Colors.green, Colors.purple, Colors.red, Colors.teal, Colors.brown];
                        return PieChartSectionData(
                          color: colors[idx % colors.length],
                          value: (e.value as num).toDouble(),
                          title: e.key,
                          radius: 60,
                          titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          // Optionnel : afficher un tooltip custom
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  children: eventsByCategory.entries.map((e) {
                    final idx = eventsByCategory.keys.toList().indexOf(e.key);
                    final colors = [Colors.blue, Colors.orange, Colors.green, Colors.purple, Colors.red, Colors.teal, Colors.brown];
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 16, height: 16, color: colors[idx % colors.length]),
                        const SizedBox(width: 6),
                        Text('${e.key} (${e.value})'),
                      ],
                    );
                  }).toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _KpiCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: color.withOpacity(0.10), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
} 