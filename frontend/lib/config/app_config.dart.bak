import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  // Configuration centralisée
  static const String _backendPort = '5050';
  static const String _webPort = '8080';
  
  // IP locale - peut être mise à jour dynamiquement
  static String _localIp = '192.168.143.80';
  
  // Méthode pour mettre à jour l'IP locale
  static void updateLocalIp(String newIp) {
    _localIp = newIp;
  }
  
  // URLs dynamiques
  static String get backendBaseUrl {
    if (kIsWeb) {
      // Pour le web, utiliser localhost
      return 'http://localhost:$_backendPort/api';
    } else {
      // Pour mobile/desktop, utiliser l'IP locale
      return 'http://$_localIp:$_backendPort/api';
    }
  }
  
  static String get webAppUrl {
    return 'http://localhost:$_webPort';
  }
  
  // URLs spécifiques
  static String get authUrl => '$backendBaseUrl/auth';
  static String get usersUrl => '$backendBaseUrl/users';
  static String get adminUrl => '$backendBaseUrl/users/admins';
  
  // Configuration pour l'invitation
  static String get invitationBaseUrl {
    if (kIsWeb) {
      return webAppUrl;
    } else {
      // Pour mobile, rediriger vers le web
      return webAppUrl;
    }
  }
} 