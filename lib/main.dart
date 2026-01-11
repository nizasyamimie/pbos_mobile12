// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

import 'presentation/screen/login.dart';
import 'presentation/screen/signup.dart';
import 'presentation/screen/customer/customer_screen.dart';
import 'presentation/screen/admin/admin_dashboard.dart';
import 'presentation/screen/pilot/pilot_flights_screen.dart';
import 'services/route_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print('🚀 App starting...');
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  print('✅ Firebase initialized');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final RouteService _routeService = RouteService();
  String _initialRoute = '/';

  @override
  void initState() {
    super.initState();
    print('🔄 MyApp: initState called');
    _determineInitialRoute();
    
    // Listen to auth state changes
    FirebaseAuth.instance.authStateChanges().listen((user) {
      print('🔄 MyApp: Auth state changed. User = ${user?.email}');
      if (user == null) {
        print('🔄 MyApp: User logged out → setting route to "/"');
        setState(() => _initialRoute = '/');
      } else {
        print('🔄 MyApp: User logged in → determining route');
        _determineInitialRoute();
      }
    });
  }

  Future<void> _determineInitialRoute() async {
    print('🔄 MyApp: _determineInitialRoute called');
    try {
      final route = await _routeService.getInitialRoute();
      print('🔄 MyApp: RouteService returned: $route');
      if (mounted) {
        print('🔄 MyApp: Setting initialRoute to: $route');
        setState(() => _initialRoute = route);
      }
    } catch (e) {
      print('❌ MyApp: Error determining route: $e');
      if (mounted) {
        setState(() => _initialRoute = '/');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    print('🏗️ MyApp: Building with initialRoute = $_initialRoute');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PBOS Mobile',
      initialRoute: _initialRoute,
      routes: {
        '/': (ctx) => const LoginScreen(),
        '/signup': (ctx) => const SignupScreen(),
        '/customer': (ctx) => const CustomerScreen(),
        '/admin/dashboard': (ctx) => const AdminDashboard(),
        '/pilot/flights': (ctx) => const PilotFlightsScreen(),
      },
      onGenerateRoute: (settings) {
        print('🔄 MyApp: onGenerateRoute called for: ${settings.name}');
        // Handle any additional routes
        return null;
      },
      onUnknownRoute: (settings) {
        print('❌ MyApp: Unknown route: ${settings.name}');
        return MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        );
      },
    );
  }
}