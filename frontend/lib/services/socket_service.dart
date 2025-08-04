import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode;
import '../config.dart';

class SocketService {
  // Singleton instance
  static final SocketService _instance = SocketService._internal();
  
  // Socket instance
  IO.Socket? _socket;
  
  // Stream controller for user status updates
  final StreamController<Map<String, dynamic>> _userStatusController = 
      StreamController<Map<String, dynamic>>.broadcast();
      
  // Stream controller for online users list
  final StreamController<Set<String>> _onlineUsersController = 
      StreamController<Set<String>>.broadcast();
  
  // Getter for online users stream
  Stream<Set<String>> get onlineUsersStream => _onlineUsersController.stream;

  // Private constructor
  SocketService._internal();

  // Factory constructor to return the same instance
  factory SocketService() => _instance;

  // Getter for user status stream
  Stream<Map<String, dynamic>> get userStatusStream => _userStatusController.stream;

  // Initialize socket connection
  void initialize() async {
    if (_socket != null) {
      if (kDebugMode) {
        print('ℹ️ La connexion WebSocket existe déjà');
      }
      return;
    }

    try {
      // Get token from shared preferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        if (kDebugMode) {
          print('No auth token found, cannot initialize WebSocket');
        }
        return;
      }

      // Initialize socket with options
      // Configuration de l'URL du serveur WebSocket
      final socketUrl = '${AppConfig.apiBaseUrl.replaceFirst(RegExp(r'http'), 'ws').replaceAll('/api', '')}';
      
      if (kDebugMode) {
        print('🔄 Tentative de connexion WebSocket à: $socketUrl');
      }

      _socket = IO.io(
        socketUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .setAuth({'token': token})
            .setPath('/socket.io/')
            .build(),
      );

      if (kDebugMode) {
        print('ℹ️ Options de connexion WebSocket configurées');
      }

      // Connection established
      _socket!.onConnect((_) {
        if (kDebugMode) {
          print('✅ Connecté au serveur WebSocket');
          print('🔌 ID de socket: ${_socket!.id}');
        }
        // Send user info after connection
        _sendUserInfo();
      });

      // Handle connection error
      _socket!.onConnectError((data) {
        if (kDebugMode) {
          print('❌ Erreur de connexion WebSocket: $data');
        }
      });

      // Handle user online event
      _socket!.on('user_online', (data) async {
        if (kDebugMode) {
          print('User online: $data');
        }
        final Map<String, dynamic> statusData = _parseSocketData(data);
        final userId = statusData['userId'];
        
        if (userId != null) {
          if (kDebugMode) {
            print('Mise à jour du statut en ligne pour l\'utilisateur: $userId');
          }
          
          // Mettre à jour le statut utilisateur
          _userStatusController.add({
            'userId': userId,
            'status': 'online',
            'timestamp': statusData['timestamp'] ?? DateTime.now().toIso8601String(),
          });
          
          // Mettre à jour la liste des utilisateurs en ligne
          await _updateOnlineUsers([userId], true);
          
          if (kDebugMode) {
            print('Statut en ligne mis à jour pour l\'utilisateur: $userId');
          }
        }
      });
      
      // Gérer la réception de la liste complète des utilisateurs en ligne
      _socket!.on('online_users', (data) {
        if (kDebugMode) {
          print('Received online users list: $data');
        }
        if (data is List) {
          final onlineUsers = Set<String>.from(data.cast<String>());
          _onlineUsersController.add(onlineUsers);
        }
      });

      // Handle user offline event
      _socket!.on('user_offline', (data) {
        if (kDebugMode) {
          print('User offline: $data');
        }
        final Map<String, dynamic> statusData = _parseSocketData(data);
        _userStatusController.add({
          'userId': statusData['userId'],
          'status': 'offline',
          'timestamp': statusData['timestamp'] ?? DateTime.now().toIso8601String(),
        });
      });

      // Handle disconnection
      _socket!.onDisconnect((_) {
        if (kDebugMode) {
          print('Disconnected from WebSocket server');
        }
      });

      // Handle errors
      _socket!.onError((error) {
        if (kDebugMode) {
          print('WebSocket error: $error');
        }
      });

      // Connect to the server
      _socket!.connect();

    } catch (e) {
      if (kDebugMode) {
        print('Error initializing WebSocket: $e');
      }
    }
  }

  // Send user info after connection is established
  void _sendUserInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString('user_data');
      final token = prefs.getString('auth_token');
      
      if (kDebugMode) {
        print('🔄 Tentative d\'envoi des informations utilisateur...');
        print('   Données utilisateur: ${userData != null ? 'présentes' : 'manquantes'}');
        print('   Token: ${token != null ? 'présent' : 'manquant'}');
      }

      if (userData != null && token != null) {
        // Parser les données utilisateur pour obtenir l'ID
        final user = jsonDecode(userData) as Map<String, dynamic>;
        final userId = user['_id'];
        
        if (kDebugMode) {
          print('🔍 Données utilisateur parsées - ID: $userId');
          print('🚀 Envoi de l\'événement user_connected pour l\'utilisateur: $userId');
          print('   ID de socket: ${_socket?.id}');
          print('   Socket connecté: ${_socket?.connected}');
        }
        
        if (userId != null) {
          // Envoyer l'événement user_connected
          _socket!.emit('user_connected', userId);
          
          // Demander la liste des utilisateurs en ligne après la connexion
          _socket!.emitWithAck('get_online_users', null, ack: (onlineUsers) {
            if (kDebugMode) {
              print('📋 Liste des utilisateurs en ligne reçue: $onlineUsers');
            }
            if (onlineUsers is List) {
              _onlineUsersController.add(Set<String>.from(onlineUsers.cast<String>()));
            }
          });
          
          if (kDebugMode) {
            print('✅ Événement user_connected émis avec succès');
          }
        } else {
          if (kDebugMode) {
            print('❌ Impossible de récupérer l\'ID utilisateur depuis les données utilisateur');
          }
        }
      } else {
        if (kDebugMode) {
          print('❌ Impossible d\'envoyer user_connected - données utilisateur ou token manquants');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'envoi des informations utilisateur: $e');
        print('Stack trace: ${e.toString()}');
      }
    }
  }

  // Check if a user is online
  Future<bool> isUserOnline(String userId) async {
    if (_socket == null || !_socket!.connected) return false;
    
    final completer = Completer<bool>();
    
    _socket!.emitWithAck('check_user_online', userId, ack: (response) {
      if (response is Map) {
        completer.complete(response['isOnline'] ?? false);
      } else if (response is bool) {
        completer.complete(response);
      } else {
        completer.complete(false);
      }
    });
    
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => false,
    );
  }

  // Get list of online users
  Future<List<String>> getOnlineUsers() async {
    if (_socket == null || !_socket!.connected) return [];
    
    final completer = Completer<List<String>>();
    
    _socket!.emitWithAck('get_online_users', null, ack: (users) {
      completer.complete(List<String>.from(users));
    });
    
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => [],
    );
  }

  // Helper to update online users list
  Future<void> _updateOnlineUsers(List<String> userIds, bool isOnline) async {
    if (_onlineUsersController.isClosed) return;
    
    try {
      if (_socket == null || !_socket!.connected) {
        if (kDebugMode) {
          print('⚠️ Impossible de mettre à jour la liste des utilisateurs en ligne: socket non connecté');
        }
        return;
      }
      
      final completer = Completer<void>();
      
      _socket!.emitWithAck('get_online_users', null, ack: (onlineUsers) {
        try {
          if (kDebugMode) {
            print('📋 Mise à jour de la liste des utilisateurs en ligne: $onlineUsers');
          }
          
          if (onlineUsers is List) {
            final onlineUsersSet = Set<String>.from(onlineUsers.cast<String>());
            
            // Ajouter ou supprimer les utilisateurs selon le statut
            if (isOnline) {
              onlineUsersSet.addAll(userIds);
            } else {
              onlineUsersSet.removeAll(userIds);
            }
            
            _onlineUsersController.add(onlineUsersSet);
            
            if (kDebugMode) {
              print('✅ Liste des utilisateurs en ligne mise à jour avec succès');
            }
          }
          completer.complete();
        } catch (e) {
          if (kDebugMode) {
            print('❌ Erreur lors de la mise à jour de la liste des utilisateurs en ligne: $e');
          }
          completer.completeError(e);
        }
      });
      
      // Attendre la réponse du serveur avec un timeout
      return completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          if (kDebugMode) {
            print('⚠️ Timeout lors de la récupération de la liste des utilisateurs en ligne');
          }
          return null;
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la mise à jour des utilisateurs en ligne: $e');
      }
      rethrow;
    }
  }

  // Méthode pour déconnecter proprement l'utilisateur
  Future<void> disconnectUser() async {
    try {
      if (_socket != null && _socket!.connected) {
        // Émettre un événement de déconnexion avant de fermer la connexion
        final prefs = await SharedPreferences.getInstance();
        final userData = prefs.getString('user_data');
        
        if (userData != null) {
          final user = jsonDecode(userData) as Map<String, dynamic>;
          final userId = user['_id'];
          
          if (userId != null) {
            _socket!.emit('user_disconnected', userId);
            // Attendre un court instant pour s'assurer que le message est envoyé
            await Future.delayed(const Duration(milliseconds: 200));
          }
        }
        
        // Fermer la connexion
        _socket?.disconnect();
        _socket?.destroy();
        _socket = null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la déconnexion: $e');
      }
    }
  }

  // Dispose resources
  void dispose() {
    disconnectUser();
    _userStatusController.close();
    if (!_onlineUsersController.isClosed) {
      _onlineUsersController.close();
    }
  }

  // Helper method to parse socket data
  Map<String, dynamic> _parseSocketData(dynamic data) {
    try {
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      } else if (data is String) {
        return Map<String, dynamic>.from(jsonDecode(data));
      }
      return {};
    } catch (e) {
      if (kDebugMode) {
        print('Error parsing socket data: $e');
      }
      return {};
    }
  }
}
