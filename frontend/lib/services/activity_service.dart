import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config.dart';

class ActivityService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/activities';

  static Future<List<dynamic>> getAllActivities() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération des activités');
    }
  }

  static Future<dynamic> createActivity(Map<String, dynamic> activity) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(activity),
    );
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la création de l\'activité');
    }
  }

  static Future<dynamic> updateActivity(String id, Map<String, dynamic> activity) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(activity),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la mise à jour de l\'activité');
    }
  }

  static Future<void> deleteActivity(String id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));
    if (response.statusCode != 204) {
      throw Exception('Erreur lors de la suppression de l\'activité');
    }
  }
} 