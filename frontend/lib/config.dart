import 'dart:io';

class AppConfig {
  static String get apiBaseUrl {
    if (Platform.isAndroid) {
      // Utiliser l'IP locale de votre machine pour les appareils physiques
      return 'http://192.168.56.80:5050';
    } else if (Platform.isIOS) {
      // Remplacez par l'IP locale de votre machine si besoin
      return 'http://localhost:5050';
    } else {
      return 'http://localhost:5050';
    }
  }

  static String get eventsApiUrl => apiBaseUrl + '/api/activities';
  static String get uploadsUrl => apiBaseUrl + '/uploads/';
} 