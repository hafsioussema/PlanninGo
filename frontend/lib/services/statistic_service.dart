import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config.dart';

class StatisticService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/statistics';

  static Future<List<dynamic>> getAllStatistics() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération des statistiques');
    }
  }

  static Future<Map<String, dynamic>> getSummaryStatistics() async {
    final response = await http.get(Uri.parse('$baseUrl/summary'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération des statistiques dynamiques');
    }
  }

  static Future<List<dynamic>> getEventsEvolution() async {
    final response = await http.get(Uri.parse('$baseUrl/events-evolution'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération de l\'évolution des événements');
    }
  }
} 