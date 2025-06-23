import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'screens/login_screen.dart';
import 'screens/user_list_screen.dart';
import 'screens/invitation_screen.dart';
import 'screens/config_screen.dart';
import 'services/auth_service.dart';
import 'config/app_config.dart';
import 'utils/ip_detector.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialiser la configuration IP au démarrage
  await _initializeApp();
  
  runApp(MyApp());
}

Future<void> _initializeApp() async {
  try {
    // Détecter l'IP locale automatiquement
    final detectedIp = await IpDetector.detectIpAddress();
    AppConfig.updateLocalIp(detectedIp);
    print('IP détectée et configurée: $detectedIp');
  } catch (e) {
    print('Erreur lors de l\'initialisation IP: $e');
    // Utiliser l'IP par défaut
    AppConfig.updateLocalIp('192.168.143.80');
  }
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Planningo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(builder: (_) => LoginScreen());
          case '/user-list':
            return MaterialPageRoute(builder: (_) => UserListScreen());
          case '/invitation':
            final args = settings.arguments as Map<String, dynamic>?;
            final token = args?['token'] as String?;
            return MaterialPageRoute(
              builder: (_) => InvitationScreen(token: token ?? ''),
            );
          case '/config':
            return MaterialPageRoute(builder: (_) => ConfigScreen());
          default:
            return MaterialPageRoute(builder: (_) => LoginScreen());
        }
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  @override
  _AuthWrapperState createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      final isLoggedIn = await AuthService.isLoggedIn();
      setState(() {
        _isLoggedIn = isLoggedIn;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoggedIn = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blue.shade800,
                Colors.blue.shade600,
                Colors.blue.shade400,
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.people,
                  size: 100,
                  color: Colors.white,
                ),
                SizedBox(height: 24),
                Text(
                  'Planningo',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 32),
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _isLoggedIn ? UserListScreen() : LoginScreen();
  }
}
