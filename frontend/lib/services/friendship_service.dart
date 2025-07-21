import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';

class FriendshipService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/friendships';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<void> sendInvitation(String toUserId) async {
    final token = await _getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/invite'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'to': toUserId}),
    );
    if (response.statusCode != 201) {
      throw Exception(jsonDecode(response.body)['message'] ?? 'Erreur lors de l\'invitation');
    }
  }

  static Future<void> respondInvitation(String friendshipId, String action) async {
    final token = await _getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/respond'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'friendshipId': friendshipId, 'action': action}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['message'] ?? 'Erreur lors de la réponse');
    }
  }

  static Future<List<dynamic>> getFriends() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception('Erreur lors de la récupération des amis');
    }
  }

  static Future<Map<String, dynamic>> getRequests() async {
    final token = await _getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/requests'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Erreur lors de la récupération des invitations');
    }
  }
} 