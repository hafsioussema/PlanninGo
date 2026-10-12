import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';

class ActivityService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/activities';
  static String get approvalsUrl => AppConfig.apiBaseUrl + '/api/event-publish-requests';

  static Future<List<dynamic>> getAllActivities() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération des activités');
    }
  }

  static Future<dynamic> createActivity(Map<String, dynamic> activity) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(activity),
    );
    
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 403) {
      final data = jsonDecode(response.body);
      if (data['data']?['requiresApproval'] == true) {
        throw Exception('REQUIRES_APPROVAL');
      } else {
        throw Exception('FORBIDDEN_SCORE');
      }
    } else if (response.statusCode == 429) {
      final data = jsonDecode(response.body);
      throw Exception('WEEKLY_LIMIT_REACHED');
    } else {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Erreur lors de la création de l\'activité');
    }
  }

  static Future<Map<String, dynamic>> createPublishRequest(Map<String, dynamic> eventData) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    // Structurer les données comme attendu par le backend
    final requestData = {
      'payload': eventData,
      'files': {} // Pour l'instant, pas de fichiers
    };
    
    final res = await http.post(
      Uri.parse(approvalsUrl),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(requestData),
    );
    
    if (res.statusCode == 201) {
      return jsonDecode(res.body);
    } else {
      final errorData = jsonDecode(res.body);
      throw Exception(errorData['error'] ?? 'Erreur lors de la création de la demande de publication');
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
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    final response = await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    
    if (response.statusCode != 204) {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Erreur lors de la suppression de l\'activité');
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

  static Future<void> rateEvent({required String activityId, required int rating, String? comment}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final res = await http.post(
      Uri.parse('$baseUrl/$activityId/ratings'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({ 'rating': rating, if (comment != null && comment.isNotEmpty) 'comment': comment }),
    );
    if (res.statusCode == 201) return;
    try {
      final data = jsonDecode(res.body);
      throw Exception(data['error'] ?? data['message'] ?? 'Erreur lors de l\'envoi de la note');
    } catch (_) {
      throw Exception('Erreur lors de l\'envoi de la note (status ${res.statusCode})');
    }
  }

  static Future<List<dynamic>> getRatings(String activityId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final res = await http.get(
      Uri.parse('$baseUrl/$activityId/ratings'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['data'] as List?) ?? [];
    }
    throw Exception('Erreur lors du chargement des notes');
  }

  static Future<void> addFeedback({required String activityId, String? text, List<XFile> images = const []}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    var uri = Uri.parse('$baseUrl/$activityId/feedback');
    var request = http.MultipartRequest('POST', uri);
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (text != null) request.fields['text'] = text;
    for (final image in images) {
      request.files.add(http.MultipartFile.fromBytes(
        'images',
        await image.readAsBytes(),
        filename: image.name,
      ));
    }
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 201) return;
    try {
      final data = jsonDecode(res.body);
      throw Exception(data['error'] ?? 'Erreur lors de l\'envoi du feedback');
    } catch (_) {
      throw Exception('Erreur lors de l\'envoi du feedback (status ${res.statusCode})');
    }
  }

  static Future<List<dynamic>> getFeedback(String activityId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final res = await http.get(
      Uri.parse('$baseUrl/$activityId/feedback'),
      headers: { if (token != null) 'Authorization': 'Bearer $token' },
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['data'] as List?) ?? [];
    }
    throw Exception('Erreur lors du chargement du feedback');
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