import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FaceRecognitionService {
  static String get baseUrl => '${AppConfig.apiBaseUrl}/api/face-recognition';

  // Enregistrer un nouveau visage
  Future<bool> registerFace(String userId, String imageBase64) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${await _getToken()}',
        },
        body: jsonEncode({
          'userId': userId,
          'imageBase64': imageBase64,
        }),
      );

      if (response.statusCode == 201) {
        return true;
      }
      throw Exception('Failed to register face');
    } catch (e) {
      print('Error registering face: $e');
      return false;
    }
  }

  // Vérifier un visage
  Future<Map<String, dynamic>> verifyFace(String imageBase64) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/verify'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'imageBase64': imageBase64,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      throw Exception('Failed to verify face');
    } catch (e) {
      print('Error verifying face: $e');
      return {'matched': false, 'message': 'Error during verification'};
    }
  }

  // Convertir l'image en base64
  String imageToBase64(List<int> imageBytes) {
    return base64Encode(imageBytes);
  }

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }
}
