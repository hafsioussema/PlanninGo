import 'package:flutter/material.dart';
import '../services/approvals_service.dart';
import 'admin_approval_guide_screen.dart';

class AdminApprovalsScreen extends StatefulWidget {
  const AdminApprovalsScreen({Key? key}) : super(key: key);

  @override
  State<AdminApprovalsScreen> createState() => _AdminApprovalsScreenState();
}

class _AdminApprovalsScreenState extends State<AdminApprovalsScreen> {
  final Set<String> _hiddenIds = <String>{};
  List<dynamic> _items = <dynamic>[];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _refresh() async {
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApprovalsService.getPending();
      if (!mounted) return;
      setState(() {
        _items = data
            .where((e) => (e['status'] ?? 'pending') == 'pending')
            .where((e) => !_hiddenIds.contains(e['_id']))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showApproveDialog(Map<String, dynamic> request) {
    final reasonController = TextEditingController();
    final rootContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Approuver l\'événement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Êtes-vous sûr de vouloir approuver cet événement ?'),
            SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Raison (optionnel)',
                hintText: 'Ex: Événement bien organisé, créateur fiable',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await ApprovalsService.approve(
                  request['_id'],
                  reason: reasonController.text.isNotEmpty ? reasonController.text : null,
                );
                if (!mounted) return;
                ScaffoldMessenger.of(rootContext).showSnackBar(
                  SnackBar(
                    content: Text('Événement approuvé avec succès !'),
                    backgroundColor: Colors.green,
                  ),
                );
                setState(() {
                  _hiddenIds.add(request['_id']);
                  _items.removeWhere((e) => e['_id'] == request['_id']);
                });
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(rootContext).showSnackBar(
                  SnackBar(
                    content: Text('Erreur: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text('Approuver'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(Map<String, dynamic> request) {
    final reasonController = TextEditingController();
    final rootContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Rejeter l\'événement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Êtes-vous sûr de vouloir rejeter cet événement ?'),
            SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Raison (recommandé)',
                hintText: 'Ex: Événement inapproprié, informations manquantes',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await ApprovalsService.reject(
                  request['_id'],
                  reason: reasonController.text.isNotEmpty ? reasonController.text : null,
                );
                if (!mounted) return;
                ScaffoldMessenger.of(rootContext).showSnackBar(
                  SnackBar(
                    content: Text('Événement rejeté'),
                    backgroundColor: Colors.red,
                  ),
                );
                setState(() {
                  _hiddenIds.add(request['_id']);
                  _items.removeWhere((e) => e['_id'] == request['_id']);
                });
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(rootContext).showSnackBar(
                  SnackBar(
                    content: Text('Erreur: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text('Rejeter'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Approvals'),
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdminApprovalGuideScreen(),
                ),
              );
            },
            tooltip: 'Guide d\'approbation',
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_error != null) {
            return Center(child: Text('Erreur: $_error'));
          }
          final items = _items;
          if (items.isEmpty) {
            return const Center(child: Text('Aucune demande en attente'));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final req = items[i];
                final creator = req['creator'];
                final payload = req['payload'] ?? {};
                return Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.pending_actions, color: Colors.orange),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                payload['title']?.toString() ?? 'Demande de publication',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        if (creator != null) ...[
                          Row(
                            children: [
                              Icon(Icons.person, size: 16, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Text(
                                'Créateur: ${creator['name'] ?? creator['email'] ?? 'Inconnu'}',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          SizedBox(height: 4),
                        ],
                        if (payload['description'] != null) ...[
                          Text(
                            'Description:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(
                            payload['description'],
                            style: TextStyle(fontSize: 12),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            if (payload['date'] != null) ...[
                              Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Text(
                                'Date: ${DateTime.tryParse(payload['date'])?.toString().substring(0, 10) ?? payload['date']}',
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                              SizedBox(width: 16),
                            ],
                            if (payload['eventType'] != null) ...[
                              Icon(Icons.public, size: 16, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Text(
                                'Type: ${payload['eventType']}',
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                        if (req['createdAt'] != null) ...[
                          SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                              SizedBox(width: 4),
                              Text(
                                'Demande reçue: ${DateTime.tryParse(req['createdAt'])?.toString().substring(0, 16) ?? req['createdAt']}',
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                        SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _showApproveDialog(req),
                              icon: Icon(Icons.check_circle, color: Colors.white),
                              label: Text('Approuver'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _showRejectDialog(req),
                              icon: Icon(Icons.cancel, color: Colors.white),
                              label: Text('Rejeter'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

