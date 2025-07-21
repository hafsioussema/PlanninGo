import 'package:flutter/material.dart';
import 'package:collection/collection.dart';

String _normalize(String s) {
  return s.toLowerCase()
      .replaceAll(RegExp(r'[àâä]'), 'a')
      .replaceAll(RegExp(r'[éèêë]'), 'e')
      .replaceAll(RegExp(r'[îï]'), 'i')
      .replaceAll(RegExp(r'[ôö]'), 'o')
      .replaceAll(RegExp(r'[ùûü]'), 'u')
      .replaceAll(RegExp(r'[ç]'), 'c');
}

class ChatProgramScreen extends StatefulWidget {
  final String date;
  final List<dynamic> planning;
  const ChatProgramScreen({Key? key, required this.date, required this.planning}) : super(key: key);

  @override
  State<ChatProgramScreen> createState() => _ChatProgramScreenState();
}

class _ChatProgramScreenState extends State<ChatProgramScreen> {
  final List<Map<String, String>> messages = [];
  final TextEditingController controller = TextEditingController();
  late List<Map<String, dynamic>> currentPlanning;

  @override
  void initState() {
    super.initState();
    // Deep copy du planning pour permettre la modification
    currentPlanning = widget.planning.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  void _sendMessage() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages.add({'from': 'user', 'text': text});
      // Analyse améliorée : "au lieu de <mot> je veux <autre>"
      final regex = RegExp(r'au lieu de (.+?) je veux (.+)', caseSensitive: false);
      final match = regex.firstMatch(text);
      if (match != null) {
        final cible = _normalize(match.group(1)!.trim());
        final remplacement = match.group(2)!.trim();
        bool replaced = false;
        for (var block in currentPlanning) {
          final titreNorm = _normalize((block['title'] ?? '').toString());
          if (titreNorm.contains(cible)) {
            block['title'] = remplacement;
            replaced = true;
          }
        }
        if (replaced) {
          messages.add({'from': 'bot', 'text': 'Votre planning a été mis à jour avec votre suggestion !'});
        } else {
          messages.add({'from': 'bot', 'text': 'Suggestion reçue, mais aucune activité correspondante trouvée.'});
        }
      } else {
        messages.add({'from': 'bot', 'text': 'Merci pour votre retour ! Nous prendrons en compte votre suggestion.'});
      }
    });
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Chat sur le programme'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(currentPlanning);
            },
            child: Text('Valider les modifications', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Programme du ${widget.date}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ...currentPlanning.map((b) => Text('- ${b['start'] ?? ''} ${b['title'] ?? ''}')).toList(),
                Divider(),
                Text('Vos messages :', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: messages.length,
              itemBuilder: (ctx, i) {
                final m = messages[i];
                final isUser = m['from'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.deepPurple.shade100 : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(m['text'] ?? ''),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: 'Écrivez votre suggestion ou modification...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _sendMessage,
                  child: Icon(Icons.send),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 