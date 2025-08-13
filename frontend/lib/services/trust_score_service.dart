import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/friendship_service.dart';
import '../services/activity_service.dart';
import '../../config.dart';

class TrustScoreService {
  static final String baseUrl = '${AppConfig.apiBaseUrl}/api';
  static const _storage = FlutterSecureStorage();

  static Future<String?> _getToken() async {
    return await _storage.read(key: 'token');
  }

  static Future<Map<String, dynamic>> getTrustScore(String userId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/trust-score/$userId',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Erreur lors de la récupération du score de confiance');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  static Future<Map<String, dynamic>> getTrustLevel(String userId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/trust-score/$userId/level',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Erreur lors de la récupération du niveau de confiance');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  static Future<Map<String, dynamic>> getPermissions(String userId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/trust-score/$userId/permissions',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Erreur lors de la récupération des permissions');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  static Future<Map<String, dynamic>> getRecommendations(String userId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/trust-score/$userId/recommendations',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Erreur lors de la récupération des recommandations');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  static Future<void> recalculate(String userId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.post(
        '$baseUrl/trust-score/$userId/recalculate',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode != 200) {
        throw Exception('Erreur lors du recalcul du score');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  static Future<void> giveReview(String userId, String type, String comment) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.post(
        '$baseUrl/trust-score/$userId/review',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
        data: {
          // le backend n'exige pas de payload spécifique pour mettre à jour le score
          // on peut envoyer un commentaire facultatif si nécessaire
          'comment': comment,
        },
      );

      if (response.statusCode != 201) {
        throw Exception('Erreur lors de l\'envoi de l\'avis');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  static Future<void> reportUser(String userId, String reason) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Token non trouvé');

      final dio = Dio();
      final response = await dio.post(
        '$baseUrl/trust-score/$userId/report',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
        data: {
          'reason': reason,
        },
      );

      if (response.statusCode != 201) {
        throw Exception('Erreur lors du signalement');
      }
    } on DioError catch (e) {
      throw Exception('Erreur de connexion: ${e.message}');
    }
  }

  // Nouvelle méthode pour vérifier si un utilisateur peut donner un avis
  static Future<bool> canGiveReview(String targetUserId) async {
    try {
      // 1. Vérifier si c'est le même utilisateur
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      if (userDataString != null) {
        final userData = jsonDecode(userDataString);
        final currentUserId = userData['_id'];
        if (currentUserId == targetUserId) {
          return false; // On ne peut pas s'évaluer soi-même
        }
      }

      // 2. Vérifier si c'est un ami
      final friends = await FriendshipService.getFriends();
      final isFriend = friends.any((friend) {
        final friendId = friend is Map ? friend['_id'] : friend.id;
        return friendId == targetUserId;
      });
      if (isFriend) {
        return true; // Les amis peuvent s'évaluer
      }

      // 3. Vérifier les événements communs
      final activities = await ActivityService.getAllActivities();
      final hasCommonEvents = activities.any((activity) {
        // Vérifier si les deux utilisateurs participent au même événement
        final participants = activity['participants'] as List? ?? [];
        final currentUserId = userDataString != null ? jsonDecode(userDataString)['_id'] : null;
        
        if (currentUserId == null) return false;
        
        final currentUserParticipates = participants.any((p) {
          final participantId = p is String ? p : (p is Map ? p['_id'] : null);
          return participantId == currentUserId;
        });
        
        final targetUserParticipates = participants.any((p) {
          final participantId = p is String ? p : (p is Map ? p['_id'] : null);
          return participantId == targetUserId;
        });
        
        return currentUserParticipates && targetUserParticipates;
      });
      
      if (hasCommonEvents) {
        return true; // Les participants aux mêmes événements peuvent s'évaluer
      }

      // 4. Vérifier si l'utilisateur cible a créé des événements problématiques
      final hasProblematicEvents = activities.any((activity) {
        final creator = activity['creator'];
        final creatorId = creator is String ? creator : (creator is Map ? creator['_id'] : null);
        
        if (creatorId != targetUserId) return false;
        
        // Vérifier si l'événement a des problèmes (signalements, etc.)
        // Pour l'instant, on considère tous les événements créés par l'utilisateur
        // comme potentiellement problématiques pour permettre l'évaluation
        return true;
      });
      
      if (hasProblematicEvents) {
        return true; // On peut évaluer les créateurs d'événements
      }

      return false; // Aucune relation trouvée
    } catch (e) {
      print('Erreur lors de la vérification des relations: $e');
      return false;
    }
  }
}
