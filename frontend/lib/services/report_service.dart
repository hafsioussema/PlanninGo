import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';

class ReportService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/reports';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<List<dynamic>> getAllReports() async {
    final token = await _getToken();
    final res = await http.get(
      Uri.parse(baseUrl),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data is Map<String, dynamic> ? (data['data'] ?? []) : data;
    }
    throw Exception('Erreur lors de la récupération des signalements');
  }

  static Future<Map<String, dynamic>> createUserReport({
    required String targetUserId,
    required String reason,
    String? reportedContent, // optionnel: passer l'ID de l'activité pour signaler via un event
  }) async {
    final token = await _getToken();
    final res = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'reason': reason,
        'targetUser': targetUserId,
        if (reportedContent != null) 'reportedContent': reportedContent,
      }),
    );
    if (res.statusCode == 201) {
      return jsonDecode(res.body);
    }
    if (res.statusCode == 409) {
      throw Exception('409: Vous avez déjà signalé cet utilisateur/contenu');
    }
    final body = res.body.isNotEmpty ? res.body : '';
    throw Exception('Erreur lors de la création du signalement${body.isNotEmpty ? ': ' + body : ''}');
  }

  static Future<Map<String, dynamic>> approveReport(String id, {String? decisionReason}) async {
    final token = await _getToken();
    final res = await http.post(
      Uri.parse('$baseUrl/$id/approve'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({ if (decisionReason != null) 'decisionReason': decisionReason }),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Erreur lors de l\'approbation du signalement');
  }

  static Future<Map<String, dynamic>> rejectReport(String id, {String? decisionReason}) async {
    final token = await _getToken();
    final res = await http.post(
      Uri.parse('$baseUrl/$id/reject'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({ if (decisionReason != null) 'decisionReason': decisionReason }),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Erreur lors du rejet du signalement');
  }
}