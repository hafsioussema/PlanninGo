import 'package:flutter/material.dart';
import '../services/trust_score_service.dart';

class TrustScoreActionDialog extends StatefulWidget {
  final String userId;
  final String userName;

  const TrustScoreActionDialog({
    Key? key,
    required this.userId,
    required this.userName,
  }) : super(key: key);

  @override
  State<TrustScoreActionDialog> createState() => _TrustScoreActionDialogState();
}

class _TrustScoreActionDialogState extends State<TrustScoreActionDialog> {
  final TextEditingController _commentController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Évaluer ${widget.userName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _commentController,
            decoration: const InputDecoration(
              labelText: 'Commentaire (optionnel)',
              hintText: 'Expliquez votre avis...',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.thumb_up, color: Colors.green),
            title: const Text('Donner un avis positif'),
            onTap: _isLoading ? null : () => _giveReview('positive'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.warning, color: Colors.red),
            title: const Text('Signaler cet utilisateur'),
            onTap: _isLoading ? null : () => _showReportConfirmation(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
      ],
    );
  }

  Future<void> _giveReview(String type) async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      await TrustScoreService.giveReview(widget.userId, type, _commentController.text.trim());
      
      if (mounted) {
        Navigator.of(context).pop();
        _showSuccessSnackBar('Avis envoyé avec succès');
      }
    } catch (e) {
      if (mounted) {
        final message = e.toString().contains('409')
            ? 'Vous avez déjà donné un avis à cet utilisateur'
            : e.toString().replaceFirst('Exception: ', '');
        _showErrorSnackBar(message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showReportConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text(
          'Êtes-vous sûr de vouloir signaler cet utilisateur ? '
          'Cette action affectera son score de confiance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Signaler'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _reportUser();
    }
  }

  Future<void> _reportUser() async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      await TrustScoreService.reportUser(widget.userId, _commentController.text.trim());
      
      if (mounted) {
        Navigator.of(context).pop();
        _showSuccessSnackBar('Signalement envoyé avec succès');
      }
    } catch (e) {
      if (mounted) {
        final message = e.toString().contains('409')
            ? 'Vous avez déjà signalé cet utilisateur'
            : e.toString().replaceFirst('Exception: ', '');
        _showErrorSnackBar(message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
