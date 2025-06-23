import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../utils/ip_detector.dart';

class ConfigScreen extends StatefulWidget {
  @override
  _ConfigScreenState createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  final TextEditingController _ipController = TextEditingController();
  bool _isDetecting = false;
  String _currentIp = '192.168.143.80';

  @override
  void initState() {
    super.initState();
    _loadCurrentIp();
  }

  void _loadCurrentIp() {
    // Extraire l'IP actuelle de l'URL du backend
    final backendUrl = AppConfig.backendBaseUrl;
    final uri = Uri.parse(backendUrl);
    _currentIp = uri.host;
    _ipController.text = _currentIp;
  }

  Future<void> _detectIp() async {
    setState(() {
      _isDetecting = true;
    });

    try {
      final detectedIp = await IpDetector.detectIpAddress();
      setState(() {
        _currentIp = detectedIp;
        _ipController.text = detectedIp;
      });
      
      // Mettre à jour la configuration
      AppConfig.updateLocalIp(detectedIp);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('IP détectée: $detectedIp'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la détection: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isDetecting = false;
      });
    }
  }

  void _updateIp() {
    final newIp = _ipController.text.trim();
    if (newIp.isNotEmpty) {
      AppConfig.updateLocalIp(newIp);
      setState(() {
        _currentIp = newIp;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('IP mise à jour: $newIp'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Configuration'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configuration des URLs',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text('IP locale actuelle: $_currentIp'),
                    SizedBox(height: 8),
                    Text('Backend URL: ${AppConfig.backendBaseUrl}'),
                    SizedBox(height: 8),
                    Text('Web App URL: ${AppConfig.webAppUrl}'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Détection automatique d\'IP',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isDetecting ? null : _detectIp,
                            icon: _isDetecting 
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(Icons.search),
                            label: Text(_isDetecting ? 'Détection...' : 'Détecter IP'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configuration manuelle',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: _ipController,
                      decoration: InputDecoration(
                        labelText: 'Adresse IP',
                        hintText: '192.168.143.80',
                        border: OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(Icons.save),
                          onPressed: _updateIp,
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Appuyez sur l\'icône de sauvegarde pour mettre à jour l\'IP',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Commandes utiles',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text('Pour obtenir votre IP locale:'),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'ipconfig getifaddr en0',
                        style: TextStyle(fontFamily: 'monospace'),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('(sur macOS)'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }
} 