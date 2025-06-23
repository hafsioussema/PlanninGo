import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

class IpDetector {
  // Méthode pour détecter l'IP locale automatiquement
  static Future<String> getLocalIpAddress() async {
    try {
      // Méthode 1: Utiliser une API externe
      final response = await http.get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['ip'];
      }
    } catch (e) {
      print('Erreur lors de la détection IP via API: $e');
    }

    try {
      // Méthode 2: Utiliser une API alternative
      final response = await http.get(Uri.parse('https://httpbin.org/ip'))
          .timeout(Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['origin'].split(',')[0].trim();
      }
    } catch (e) {
      print('Erreur lors de la détection IP via httpbin: $e');
    }

    // Fallback: IP par défaut
    return '192.168.143.80';
  }

  // Méthode pour détecter l'IP locale sur le réseau local
  static Future<String> getLocalNetworkIp() async {
    try {
      // Obtenir toutes les interfaces réseau
      final interfaces = await NetworkInterface.list();
      
      for (NetworkInterface interface in interfaces) {
        // Ignorer les interfaces loopback et les interfaces non actives
        if (interface.name.startsWith('lo') || 
            interface.name.startsWith('docker') ||
            interface.name.startsWith('veth')) {
          continue;
        }
        
        for (InternetAddress address in interface.addresses) {
          // Chercher une adresse IPv4 privée
          if (address.type == InternetAddressType.IPv4 && 
              address.address.startsWith('192.168.')) {
            return address.address;
          }
        }
      }
    } catch (e) {
      print('Erreur lors de la détection IP locale: $e');
    }
    
    // Fallback
    return '192.168.143.80';
  }

  // Méthode complète pour détecter l'IP
  static Future<String> detectIpAddress() async {
    // Essayer d'abord l'IP locale du réseau
    String localIp = await getLocalNetworkIp();
    if (localIp != '192.168.143.80') {
      return localIp;
    }
    
    // Sinon, essayer l'IP publique
    return await getLocalIpAddress();
  }
} 