import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  static String get apiBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:5050';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:5050';
    } else if (Platform.isIOS) {
      // Remplacez par l'IP locale de votre machine si besoin
      return 'http://localhost:5050';
    } else {
      return 'http://localhost:5050';
    }
  }

  static String get eventsApiUrl => apiBaseUrl + '/api/activities';
  static String get uploadsUrl => apiBaseUrl + '/uploads/';
  static String get approvalsUrl => apiBaseUrl + '/api/event-publish-requests';
} 