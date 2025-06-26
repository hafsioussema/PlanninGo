import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';

class AdminService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/users/admins';

  static Future<void> createAdmin({required String name, required String email}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'email': email,
        'location': {
          'type': 'Point',
          'coordinates': [0, 0]
        }
      }),
    );
    if (response.statusCode != 201) {
      throw Exception(jsonDecode(response.body)['message'] ?? 'Erreur lors de la création de l\'admin');
    }
  }
} 