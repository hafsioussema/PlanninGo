import 'dart:convert';
import '../models/user.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';

final String baseUrl = AppConfig.apiBaseUrl + '/api/users';

class UserService {
  // GET all users
  static Future<List<User>> getUsers() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('auth_token');
  final headers = <String, String>{};
  if (token != null) {
    headers['Authorization'] = 'Bearer $token';
  }
  final response = await http.get(Uri.parse(baseUrl), headers: headers);
  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    final List usersRaw = data['users'] ?? [];
    return usersRaw.map((u) => User.fromJson(u)).toList();
  } else {
    throw Exception('Erreur lors de la récupération des utilisateurs');
  }
}

  // GET all users as Map (for new interface)
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.get(Uri.parse(baseUrl), headers: headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List usersRaw = data['users'] ?? [];
      return usersRaw.map((u) => Map<String, dynamic>.from(u)).toList();
    } else {
      throw Exception('Erreur lors de la récupération des utilisateurs');
    }
  }

  // POST create user
  static Future<dynamic> createUser(Map<String, dynamic> user) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(user),
    );
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la création de l\'utilisateur');
    }
  }

  // PUT update user
  static Future<dynamic> updateUser(String id, Map<String, dynamic> user) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(user),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la mise à jour de l\'utilisateur');
    }
  }

  // DELETE user
  static Future<void> deleteUser(String id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));
    if (response.statusCode != 204) {
      throw Exception('Erreur lors de la suppression de l\'utilisateur');
    }
  }

  // GET profile of current user
  static Future<Map<String, dynamic>> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.get(Uri.parse('$baseUrl/me'), headers: headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['user'];
    } else {
      throw Exception('Erreur lors de la récupération du profil');
    }
  }

  // PATCH update profile of current user
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> updates) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.patch(
      Uri.parse('$baseUrl/me'),
      headers: headers,
      body: jsonEncode(updates),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['user'];
    } else {
      throw Exception('Erreur lors de la mise à jour du profil');
    }
  }

  // PATCH upload profile photo
  static Future<String> uploadProfilePhoto(XFile imageFile) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final uri = Uri.parse('$baseUrl/me/photo');
    final request = http.MultipartRequest('PATCH', uri);
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(http.MultipartFile.fromBytes(
      'photo',
      await imageFile.readAsBytes(),
      filename: imageFile.name,
    ));
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['photo'];
    } else {
      throw Exception('Erreur lors de l\'upload de la photo');
    }
  }

  static Future<void> changePassword({required String oldPassword, required String newPassword}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.patch(
      Uri.parse('$baseUrl/me/password'),
      headers: headers,
      body: jsonEncode({
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      }),
    );
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Erreur lors du changement de mot de passe');
    }
  }

  static Future<List<dynamic>> getAllPreferences() async {
    final response = await http.get(Uri.parse(AppConfig.apiBaseUrl + '/api/preferences'));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data;
    } else {
      throw Exception('Erreur lors de la récupération des préférences');
    }
  }

  // Obtenir le profil public d'un utilisateur
  static Future<Map<String, dynamic>> getPublicProfile(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/users/$userId/profile'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['user'];
      } else {
        throw Exception('Erreur lors de la récupération du profil: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Obtenir les statistiques d'un utilisateur
  static Future<Map<String, dynamic>> getUserStats(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/users/$userId/stats'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['stats'];
      } else {
        throw Exception('Erreur lors de la récupération des statistiques: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Obtenir le profil complet d'un utilisateur (avec authentification)
  static Future<Map<String, dynamic>> getUserProfile(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Token d\'authentification manquant');
      }

      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/users/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['user'];
      } else {
        throw Exception('Erreur lors de la récupération du profil: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Mettre à jour les préférences de l'utilisateur
  static Future<void> updatePreferences(List<String> preferenceIds) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Token d\'authentification manquant');
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/me/preferences'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'preferences': preferenceIds,
        }),
      );

      if (response.statusCode != 200) {
        String errorMessage = 'Erreur lors de la mise à jour des préférences';
        try {
          final data = jsonDecode(response.body);
          errorMessage = data['message'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Erreur serveur: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Erreur lors de la mise à jour des préférences: $e');
    }
  }

  // Marquer l'onboarding comme terminé
  static Future<void> markOnboardingComplete() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Token d\'authentification manquant');
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/me/onboarding'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'onboardingCompleted': true,
        }),
      );

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Erreur lors de la mise à jour de l\'onboarding');
      }

      // Sauvegarder localement que l'onboarding est terminé
      await prefs.setBool('onboarding_completed', true);
    } catch (e) {
      throw Exception('Erreur lors de la mise à jour de l\'onboarding: $e');
    }
  }

  // Vérifier si l'onboarding est terminé
  static Future<bool> isOnboardingCompleted() async {
    try {
      // Vérifier d'abord le stockage local pour une réponse rapide
      final prefs = await SharedPreferences.getInstance();
      final localOnboarding = prefs.getBool('onboarding_completed');
      
      // Si l'onboarding est marqué comme terminé localement, retourner true
      if (localOnboarding == true) {
        return true;
      }
      
      // Sinon, vérifier l'état côté serveur
      final token = prefs.getString('auth_token');
      if (token == null) return false;
      
      final response = await http.get(
        Uri.parse('$baseUrl/me/onboarding'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final serverOnboarding = data['onboardingCompleted'] ?? false;
        
        // Mettre à jour le stockage local avec la valeur du serveur
        await prefs.setBool('onboarding_completed', serverOnboarding);
        
        return serverOnboarding;
      }
      
      // En cas d'erreur, conserver la valeur locale
      return localOnboarding ?? false;
    } catch (e) {
      // En cas d'erreur, retourner false pour forcer l'onboarding
      return false;
    }
  }

  static Future<List<dynamic>> getSuggestions(String? token) async {
    final headers = <String, String>{};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.get(Uri.parse('$baseUrl/suggestions'), headers: headers);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception('Erreur lors de la récupération des suggestions');
    }
  }

  static Future<List<dynamic>> searchUsers(String query, String? token) async {
    final headers = <String, String>{};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.get(Uri.parse('$baseUrl/search?query=$query'), headers: headers);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception('Erreur lors de la recherche d\'utilisateurs');
    }
  }

  static Future<List<dynamic>> getSuggestionsByDistance(String token, double longitude, double latitude, int maxDistance) async {
    final response = await http.get(
      Uri.parse('$baseUrl/suggestions?longitude=$longitude&latitude=$latitude&maxDistance=$maxDistance'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Erreur lors de la récupération des suggestions par distance');
    }
  }

  // Ajouter une activité aux favoris
  static Future<List<dynamic>> addFavorite(String activityId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.post(
      Uri.parse('$baseUrl/me/favorites/add'),
      headers: headers,
      body: jsonEncode({'activityId': activityId}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['favorites'] ?? [];
    } else {
      throw Exception('Erreur lors de l\'ajout aux favoris');
    }
  }

  // Retirer une activité des favoris
  static Future<List<dynamic>> removeFavorite(String activityId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.post(
      Uri.parse('$baseUrl/me/favorites/remove'),
      headers: headers,
      body: jsonEncode({'activityId': activityId}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['favorites'] ?? [];
    } else {
      throw Exception('Erreur lors du retrait des favoris');
    }
  }

  // Récupérer la liste des favoris
  static Future<List<dynamic>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final headers = <String, String>{};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await http.get(
      Uri.parse('$baseUrl/me/favorites'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['favorites'] ?? [];
    } else {
      throw Exception('Erreur lors de la récupération des favoris');
    }
  }
}