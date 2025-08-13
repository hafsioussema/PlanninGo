import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';

class ApprovalsService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/event-publish-requests';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<List<dynamic>> getPending() async {
    final token = await _getToken();
    final res = await http.get(
      Uri.parse(baseUrl + '?status=pending'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final list = data is Map<String, dynamic> ? (data['data'] ?? []) : (data as List<dynamic>);
      return (list as List);
    }
    throw Exception('Erreur lors du chargement des demandes');
  }

  static Future<Map<String, dynamic>> approve(String id, {String? reason}) async {
    final token = await _getToken();
    final res = await http.patch(
      Uri.parse('$baseUrl/$id/approve'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({ if (reason != null && reason.isNotEmpty) 'decisionReason': reason }),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    try {
      final data = jsonDecode(res.body);
      throw Exception(data['error'] ?? data['message'] ?? 'Erreur lors de l\'approbation (status ${res.statusCode})');
    } catch (_) {
      throw Exception('Erreur lors de l\'approbation (status ${res.statusCode})');
    }
  }

  static Future<Map<String, dynamic>> reject(String id, {String? reason}) async {
    final token = await _getToken();
    final res = await http.patch(
      Uri.parse('$baseUrl/$id/reject'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({ if (reason != null && reason.isNotEmpty) 'decisionReason': reason }),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    try {
      final data = jsonDecode(res.body);
      throw Exception(data['error'] ?? data['message'] ?? 'Erreur lors du rejet (status ${res.statusCode})');
    } catch (_) {
      throw Exception('Erreur lors du rejet (status ${res.statusCode})');
    }
  }
}

