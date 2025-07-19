import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import 'auth_service.dart';

class MessageService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api';

  // Obtenir le token d'authentification
  static Future<String?> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // Créer un nouveau message
  static Future<Map<String, dynamic>> createMessage({
    required String content,
    required String activityId,
    String? messageType,
    String? imageUrl,
  }) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.post(
        Uri.parse('$baseUrl/messages'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'content': content,
          'activityId': activityId,
          'messageType': messageType ?? 'text',
          'imageUrl': imageUrl,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Erreur lors de l\'envoi du message: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Obtenir les messages d'une activité
  static Future<List<Map<String, dynamic>>> getMessagesByActivity({
    required String activityId,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.get(
        Uri.parse('$baseUrl/messages/activity/$activityId?page=$page&limit=$limit'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception('Erreur lors de la récupération des messages: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Obtenir le nombre de messages non lus
  static Future<int> getUnreadCount(String activityId) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.get(
        Uri.parse('$baseUrl/messages/activity/$activityId/unread'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data']['unreadCount'];
      } else {
        throw Exception('Erreur lors de la récupération du nombre de messages non lus: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Marquer tous les messages comme lus
  static Future<void> markAllAsRead(String activityId) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.post(
        Uri.parse('$baseUrl/messages/activity/$activityId/read'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Erreur lors du marquage des messages: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Obtenir les activités avec des messages non lus
  static Future<List<Map<String, dynamic>>> getActivitiesWithUnreadMessages() async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.get(
        Uri.parse('$baseUrl/messages/unread-activities'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception('Erreur lors de la récupération des activités: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Obtenir le dernier message d'une activité
  static Future<Map<String, dynamic>?> getLastMessage(String activityId) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.get(
        Uri.parse('$baseUrl/messages/activity/$activityId/last'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      } else {
        throw Exception('Erreur lors de la récupération du dernier message: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Modifier un message
  static Future<Map<String, dynamic>> updateMessage({
    required String messageId,
    required String content,
  }) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.put(
        Uri.parse('$baseUrl/messages/$messageId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'content': content,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Erreur lors de la modification du message: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Supprimer un message
  static Future<void> deleteMessage(String messageId) async {
    try {
      final token = await _getAuthToken();
      if (token == null) throw Exception('Non authentifié');

      final response = await http.delete(
        Uri.parse('$baseUrl/messages/$messageId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Erreur lors de la suppression du message: ${response.body}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }
} 