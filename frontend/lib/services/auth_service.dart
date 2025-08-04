import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'socket_service.dart';
import '../../config.dart';

class AuthService {
  static String get baseUrl => AppConfig.apiBaseUrl + '/api/auth';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  // Register user
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    Map<String, dynamic>? location,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          if (location != null) 'location': location,
        }),
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 201) {
        // Sauvegarder le token
        await _saveToken(data['token']);
        await _secureStorage.write(key: 'token', value: data['token']);
        await _saveUser(data['user']);
        
        // S'assurer que l'onboarding n'est pas marqué comme terminé pour un nouvel utilisateur
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('onboarding_completed', false);
        
        return data;
      } else {
        throw Exception(data['message'] ?? 'Erreur lors de l\'inscription');
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Login user
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(
        Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Délai d\'attente dépassé. Vérifiez votre connexion internet.');
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        // Succès : on ne teste pas data['success'] mais le code HTTP
        await _saveToken(data['token']);
        await _secureStorage.write(key: 'token', value: data['token']);
        await _saveUser(data['user']);
        return data;
      } else {
        // Gérer les erreurs du backend de façon robuste
        String errorMessage = 'Email ou mot de passe incorrect';
        if (data is Map && data['message'] != null && data['message'] is String) {
          errorMessage = data['message'];
        } else if (data is Map && data['error'] != null && data['error'] is Map && data['error']['message'] is String) {
          errorMessage = data['error']['message'];
        }
        throw Exception(errorMessage);
      }
    } on FormatException catch (e) {
      throw Exception('Erreur de format de réponse: $e');
    } on SocketException catch (e) {
      throw Exception('Erreur de connexion au serveur: $e');
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Erreur de connexion: $e');
    }
  }

  // Logout user
  static Future<void> logout() async {
    try {
      // D'abord, se déconnecter du WebSocket
      try {
        final socketService = SocketService();
        await socketService.disconnectUser();
      } catch (e) {
        if (kDebugMode) {
          print('Erreur lors de la déconnexion WebSocket: $e');
        }
      }
      
      // Ensuite, appeler le logout API
      final token = await _getToken();
      if (token != null) {
        await http.post(
          Uri.parse('$baseUrl/logout'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        );
      }
    } catch (e) {
      // Ignorer les erreurs lors du logout
      if (kDebugMode) {
        print('Erreur lors du logout: $e');
      }
    } finally {
      // Supprimer les données locales
      await _clearLocalData();
    }
  }

  // Get current user
  static Future<Map<String, dynamic>?> getCurrentUser() async {
    try {
      final token = await _getToken();
      if (token == null) return null;

      final response = await http.get(
        Uri.parse('$baseUrl/me'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['user'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final token = await _getToken();
    return token != null;
  }

  // Helper methods for local storage
  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<void> _saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> _getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    print('DEBUG _getUser userData: ' + userData.toString());
    if (userData != null) {
      return jsonDecode(userData);
    }
    return null;
  }

  static Future<void> _clearLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }

  static Future<Map<String, dynamic>?> getUser() async {
    return await _getUser();
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static String? getUserIdSync() {
    // Attention : cette méthode est synchrone, elle ne doit être utilisée que pour des usages UI rapides
    // Si besoin d'une version asynchrone, utiliser getUser()
    final prefs = SharedPreferences.getInstance();
    // Ceci est asynchrone, mais pour l'exemple, on suppose que tu as déjà chargé l'utilisateur ailleurs
    // Pour une vraie version synchrone, il faudrait stocker l'ID en mémoire au login
    // Ici, on retourne null si non trouvé
    // (À adapter selon ton flux d'authentification)
    return null;
  }
} 