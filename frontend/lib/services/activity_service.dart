import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';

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

  static Future<void> joinActivity(String activityId, [String? message]) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    final body = <String, dynamic>{};
    if (message != null && message.isNotEmpty) {
      body['message'] = message;
    }
    
    final response = await http.patch(
      Uri.parse('$baseUrl/$activityId/join'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Erreur lors de la participation à l\'événement');
    }
  }

  static Future<void> acceptParticipant(String activityId, String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final response = await http.patch(
      Uri.parse('$baseUrl/$activityId/accept'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'userId': userId}),
    );
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Erreur lors de l\'acceptation');
    }
  }

  static Future<void> rejectParticipant(String activityId, String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final response = await http.patch(
      Uri.parse('$baseUrl/$activityId/reject'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'userId': userId}),
    );
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Erreur lors du refus');
    }
  }

  /// Génère un programme personnalisé pour l'utilisateur connecté
  Future<List<dynamic>> generateProgram({List<String>? dates}) async {
    const storage = FlutterSecureStorage();
    final token = await storage.read(key: 'token');
    print('TOKEN envoyé: $token');
    if (token == null) {
      throw Exception('Session expirée, veuillez vous reconnecter.');
    }
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/program/generate'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: dates != null ? json.encode({'dates': dates}) : null,
      ).timeout(Duration(seconds: 10));
      print('RESPONSE STATUS: ${response.statusCode}');
      print('RESPONSE BODY: ${response.body}');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['planning'] ?? [];
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Session expirée ou non autorisée. Veuillez vous reconnecter.');
      } else {
        throw Exception('Erreur lors de la génération du programme');
      }
    } on TimeoutException {
      throw Exception('Le serveur ne répond pas. Veuillez réessayer plus tard.');
    } catch (e) {
      throw Exception('Erreur réseau : $e');
    }
  }
} 