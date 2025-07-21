import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'chat_program_screen.dart';

class DayProgramScreen extends StatefulWidget {
  final List<dynamic> planning;
  const DayProgramScreen({Key? key, required this.planning}) : super(key: key);

  @override
  State<DayProgramScreen> createState() => _DayProgramScreenState();
}

class _DayProgramScreenState extends State<DayProgramScreen> with SingleTickerProviderStateMixin {
  late final Map<String, List<dynamic>> byDate;
  late final List<String> dates;
  late TabController _tabController;
  final Map<String, Set<int>> checked = {};

  @override
  void initState() {
    super.initState();
    byDate = {};
    for (final item in widget.planning) {
      final date = item['date'] ?? '';
      byDate.putIfAbsent(date, () => []).add(item);
    }
    dates = byDate.keys.toList()..sort();
    _tabController = TabController(length: dates.length, vsync: this);
    for (final d in dates) {
      checked[d] = <int>{};
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  IconData _iconForBlock(String title) {
    final t = title.toLowerCase();
    if (t.contains('réveil')) return Icons.wb_twilight;
    if (t.contains('petit-déjeuner')) return Icons.free_breakfast;
    if (t.contains('sport')) return Icons.fitness_center;
    if (t.contains('lecture')) return Icons.menu_book;
    if (t.contains('déjeuner')) return Icons.lunch_dining;
    if (t.contains('sieste')) return Icons.bedtime;
    if (t.contains('balade') || t.contains('visite')) return Icons.directions_walk;
    if (t.contains('jeux')) return Icons.sports_esports;
    if (t.contains('dîner')) return Icons.dinner_dining;
    if (t.contains('film') || t.contains('série')) return Icons.tv;
    if (t.contains('préparation')) return Icons.alarm;
    return Icons.event_note;
  }

  Color _colorForBlock(String title) {
    final t = title.toLowerCase();
    if (t.contains('réveil')) return Colors.orange.shade100;
    if (t.contains('petit-déjeuner')) return Colors.yellow.shade100;
    if (t.contains('sport')) return Colors.green.shade100;
    if (t.contains('lecture')) return Colors.blue.shade100;
    if (t.contains('déjeuner')) return Colors.orange.shade200;
    if (t.contains('sieste')) return Colors.blueGrey.shade100;
    if (t.contains('balade') || t.contains('visite')) return Colors.lightGreen.shade100;
    if (t.contains('jeux')) return Colors.purple.shade100;
    if (t.contains('dîner')) return Colors.red.shade100;
    if (t.contains('film') || t.contains('série')) return Colors.indigo.shade100;
    if (t.contains('préparation')) return Colors.teal.shade100;
    return Colors.grey.shade100;
  }

  void _toggleCheck(String date, int idx) {
    setState(() {
      if (checked[date]!.contains(idx)) {
        checked[date]!.remove(idx);
      } else {
        checked[date]!.add(idx);
      }
    });
  }

  void _shareProgram(String date) {
    final items = byDate[date]!;
    final text = StringBuffer('Programme du $date\n');
    for (final block in items) {
      final start = block['start'] ?? '';
      final end = block['end'] ?? '';
      final title = block['title'] ?? '';
      text.writeln('$start-$end : $title');
    }
    // Ici, tu pourrais utiliser le package "share_plus" pour partager, mais on affiche juste un dialog pour la démo
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Partager'),
        content: SelectableText(text.toString()),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Fermer'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Programme détaillé'),
        backgroundColor: Colors.deepPurple,
        bottom: dates.length > 1
            ? TabBar(
                controller: _tabController,
                isScrollable: true,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.deepPurple, width: 2),
                ),
                labelColor: Colors.deepPurple,
                unselectedLabelColor: Colors.white,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
                tabs: dates.map((d) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Tab(text: DateFormat('E dd/MM', 'fr_FR').format(DateTime.parse(d))),
                )).toList(),
              )
            : null,
        actions: [
          if (dates.isNotEmpty)
            IconButton(
              icon: Icon(Icons.share),
              onPressed: () => _shareProgram(dates[_tabController.index]),
              tooltip: 'Partager',
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: Duration(milliseconds: 400),
        child: TabBarView(
          controller: _tabController,
          children: dates.map((date) {
            final items = byDate[date]!;
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final block = items[i];
                final checkedBlock = checked[date]!.contains(i);
                return AnimatedContainer(
                  duration: Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    color: checkedBlock ? Colors.green.shade50 : _colorForBlock(block['title'] ?? ''),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: checkedBlock ? Colors.green : Colors.transparent, width: 2),
                  ),
                  child: ListTile(
                    leading: Icon(_iconForBlock(block['title'] ?? ''), color: Colors.deepPurple),
                    title: Text(block['title'] ?? '', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${block['start'] ?? block['hour'] ?? ''} - ${block['end'] ?? ''}'),
                    trailing: Checkbox(
                      value: checkedBlock,
                      onChanged: (_) => _toggleCheck(date, i),
                      activeColor: Colors.green,
                    ),
                  ),
                );
              },
            );
          }).toList(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final date = dates[_tabController.index];
          final planning = byDate[date]!;
          final updatedPlanning = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (ctx) => ChatProgramScreen(date: date, planning: planning),
            ),
          );
          if (updatedPlanning != null) {
            setState(() {
              byDate[date] = List<Map<String, dynamic>>.from(updatedPlanning);
            });
          }
        },
        icon: Icon(Icons.chat),
        label: Text('Discuter/Modifier mon programme'),
        backgroundColor: Colors.deepPurple,
      ),
    );
  }
} 