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
} 