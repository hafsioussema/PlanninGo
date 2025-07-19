import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class PreferenceService {
  static Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/categories'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        throw Exception('Erreur lors du chargement des catégories');
      }
    } catch (e) {
      // Retourner des données par défaut en cas d'erreur
      return [
        {'_id': '1', 'name': 'Sport', 'icon': '🏃‍♂️'},
        {'_id': '2', 'name': 'Musique', 'icon': '🎵'},
        {'_id': '3', 'name': 'Art & Culture', 'icon': '🎨'},
        {'_id': '4', 'name': 'Technologie', 'icon': '💻'},
        {'_id': '5', 'name': 'Cuisine', 'icon': '🍳'},
        {'_id': '6', 'name': 'Voyage', 'icon': '✈️'},
        {'_id': '7', 'name': 'Éducation', 'icon': '📚'},
        {'_id': '8', 'name': 'Business', 'icon': '💼'},
        {'_id': '9', 'name': 'Santé & Bien-être', 'icon': '🧘‍♀️'},
        {'_id': '10', 'name': 'Jeux', 'icon': '🎮'},
      ];
    }
  }

  static Future<List<Map<String, dynamic>>> getPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/preferences'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        throw Exception('Erreur lors du chargement des préférences');
      }
    } catch (e) {
      // Retourner des données par défaut en cas d'erreur
      return [
        {'_id': '1', 'name': 'Activités en plein air', 'icon': '🌳'},
        {'_id': '2', 'name': 'Événements culturels', 'icon': '🎭'},
        {'_id': '3', 'name': 'Networking', 'icon': '🤝'},
        {'_id': '4', 'name': 'Apprentissage', 'icon': '📖'},
        {'_id': '5', 'name': 'Divertissement', 'icon': '🎪'},
        {'_id': '6', 'name': 'Sport & Fitness', 'icon': '💪'},
        {'_id': '7', 'name': 'Musique & Concerts', 'icon': '🎤'},
        {'_id': '8', 'name': 'Gastronomie', 'icon': '🍽️'},
      ];
    }
  }

  static Future<List<Map<String, dynamic>>> getSuggestedEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/activities/suggestions'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        throw Exception('Erreur lors du chargement des suggestions');
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des suggestions: $e');
    }
  }
} 