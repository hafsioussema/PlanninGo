import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config.dart';

class ReportService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/reports';

  static Future<List<dynamic>> getAllReports() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération des signalements');
    }
  }

  static Future<void> deleteReport(String id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));
    if (response.statusCode != 204) {
      throw Exception('Erreur lors de la suppression du signalement');
    }
  }

  // Optionnel : marquer comme traité (si endpoint existe)
  static Future<void> markAsResolved(String id) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'status': 'resolved'}),
    );
    if (response.statusCode != 200) {
      throw Exception('Erreur lors du traitement du signalement');
    }
  }
} 