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

  /// Resolves the image paths returned by the API into browser/device-safe URLs.
  /// The backend normally stores just the uploaded filename, but older records may
  /// contain an /uploads/... path or an absolute URL.
  static String? resolveMediaUrl(dynamic value) {
    if (value == null) return null;

    var raw = value.toString().trim();
    if (raw.isEmpty || raw.startsWith('file:')) return null;
    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('data:')) {
      return raw;
    }

    raw = raw.replaceAll('\\\\', '/');
    while (raw.startsWith('/')) {
      raw = raw.substring(1);
    }

    if (raw.startsWith('uploads/')) {
      return '$apiBaseUrl/$raw';
    }
    if (raw.startsWith('api/uploads/')) {
      return '$apiBaseUrl/$raw';
    }

    return '$uploadsUrl$raw';
  }

  /// Picks the event cover first, then the first gallery image as a fallback.
  static String? eventImageUrl(dynamic event) {
    if (event is! Map) return null;

    final thumbnail = resolveMediaUrl(event['thumbnail']);
    if (thumbnail != null) return thumbnail;

    final images = event['images'];
    if (images is List) {
      for (final image in images) {
        final url = resolveMediaUrl(image);
        if (url != null) return url;
      }
    }
    return null;
  }
} 