import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/user_list_screen.dart';
import 'screens/invitation_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/interest_selection_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'services/socket_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  
  // Initialiser les préférences partagées
  final prefs = await SharedPreferences.getInstance();
  
  runApp(
    SocketServiceProvider(
      child: MyApp(),
    ),
  );
}

// Fournisseur de service WebSocket pour l'application
class SocketServiceProvider extends StatefulWidget {
  final Widget child;

  const SocketServiceProvider({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  _SocketServiceProviderState createState() => _SocketServiceProviderState();

  static _SocketServiceProviderState? of(BuildContext context) {
    return context.findAncestorStateOfType<_SocketServiceProviderState>();
  }
}

class _SocketServiceProviderState extends State<SocketServiceProvider> with WidgetsBindingObserver {
  final SocketService _socketService = SocketService();
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeSocket();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _socketService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Se reconnecter lors du retour à l'application
      _initializeSocket();
    } else if (state == AppLifecycleState.paused) {
      // Nettoyer les ressources lors de la mise en arrière-plan
      _socketService.dispose();
    }
  }

  Future<void> _initializeSocket() async {
    if (!_isInitialized) {
      _socketService.initialize();
      _isInitialized = true;
    }
  }

  SocketService get socketService => _socketService;

  @override
  Widget build(BuildContext context) => widget.child;
}

class MyApp extends StatelessWidget {
  final Color primaryColor = Color(0xFF123B5C);
  final Color accentColor = Color(0xFF0F9D8A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catalyst',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: accentColor,
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FA),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: primaryColor,
          elevation: 0,
          scrolledUnderElevation: 1,
          surfaceTintColor: Colors.white,
          titleTextStyle: const TextStyle(
            color: Color(0xFF123B5C),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          iconTheme: IconThemeData(color: primaryColor),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: Color(0xFF123B5C),
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          headlineMedium: TextStyle(
            color: Color(0xFF123B5C),
            fontWeight: FontWeight.w700,
          ),
          titleLarge: TextStyle(
            color: Color(0xFF123B5C),
            fontWeight: FontWeight.w700,
          ),
          titleMedium: TextStyle(
            color: Color(0xFF123B5C),
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: TextStyle(color: Color(0xFF243447)),
          bodyMedium: TextStyle(color: Color(0xFF475569)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFCBD5E1),
            disabledForegroundColor: Colors.white,
            minimumSize: const Size(44, 46),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryColor,
            minimumSize: const Size(44, 46),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            side: const BorderSide(color: Color(0xFFD7E1EA)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: accentColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD7E1EA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD7E1EA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accentColor, width: 1.6),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDC2626)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.6),
          ),
          labelStyle: const TextStyle(color: Color(0xFF526579)),
          hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
          prefixIconColor: primaryColor,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shadowColor: const Color(0x120F172A),
          surfaceTintColor: Colors.white,
          margin: const EdgeInsets.all(8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE6ECF2)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: Colors.white,
          selectedColor: const Color(0xFFE5F7F4),
          checkmarkColor: accentColor,
          labelStyle: const TextStyle(color: Color(0xFF334155)),
          secondaryLabelStyle: const TextStyle(color: Color(0xFF123B5C)),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        ),
        navigationRailTheme: NavigationRailThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE5F7F4),
          selectedIconTheme: IconThemeData(color: accentColor),
          unselectedIconTheme: const IconThemeData(color: Color(0xFF64748B)),
          selectedLabelTextStyle: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelTextStyle: const TextStyle(color: Color(0xFF64748B)),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE6ECF2),
          thickness: 1,
          space: 1,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: primaryColor,
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: accentColor,
          linearTrackColor: const Color(0xFFE5E7EB),
        ),
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      onGenerateRoute: (settings) {
        // Handle /invitation?token=... route
        if (settings.name != null && settings.name!.startsWith('/invitation')) {
          final uri = Uri.parse(settings.name!);
          final token = uri.queryParameters['token'] ?? '';
          return MaterialPageRoute(
            builder: (context) => InvitationScreen(token: token),
            settings: settings,
          );
        }
        // Route to profile
        if (settings.name == '/profile') {
          return MaterialPageRoute(builder: (context) => const ProfileScreen());
        }
        // Default route
        return MaterialPageRoute(builder: (context) => AuthWrapper());
      },
      home: AuthWrapper(),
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
  bool _onboardingCompleted = false;
  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      final isLoggedIn = await AuthService.isLoggedIn();
      if (isLoggedIn) {
        // Get updated user profile
        final user = await UserService.getProfile();
        // Ensure the preferences field exists and is an array
        if (user['preferences'] == null) {
          user['preferences'] = [];
        }
        
        // Check if onboarding is completed
        final onboardingCompleted = await UserService.isOnboardingCompleted();
        
        setState(() {
          _isLoggedIn = true;
          _isLoading = false;
          _user = user;
          _onboardingCompleted = onboardingCompleted;
        });
      } else {
        setState(() {
          _isLoggedIn = false;
          _isLoading = false;
          _user = null;
          _onboardingCompleted = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoggedIn = false;
        _isLoading = false;
        _user = null;
        _onboardingCompleted = false;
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
                Color(0xFF123B5C),
                Color(0xFF0F9D8A),
                Color(0xFF65DCC8),
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.bolt_rounded,
                  size: 100,
                  color: Colors.white,
                ),
                SizedBox(height: 24),
                Text(
                  'Catalyst',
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

    if (!_isLoggedIn) {
      return LoginScreen();
    }
    
    // Redirect based on role
    if (_user != null && _user!['role'] == 'admin') {
      return AdminHomeScreen();
    }
    
    // Check if onboarding is needed
    if (!_onboardingCompleted) {
      return OnboardingScreen();
    }
    
    return HomeScreen();
  }
}
