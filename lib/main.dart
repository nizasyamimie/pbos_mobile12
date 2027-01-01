import 'package:flutter/material.dart'; // Flutter framework, provides tool to builds the app
import 'package:firebase_core/firebase_core.dart'; //connector  to firebase
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart'; // file that tells which firebase file we connect to
import 'pages/login.dart';
import 'pages/signup.dart';
import 'pages/admin/admin_dashboard.dart';
import 'pages/customer/customer_screen.dart';
import 'pages/pilot/pilot_screen.dart';
import 'services/route_service.dart';

void main() async { //entry point of the app, async allow to use "await" 
  WidgetsFlutterBinding.ensureInitialized(); //connect dart to Android/iOS
  print('🚀 App starting...');

  await dotenv.load(fileName: ".env");
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  print(' Firebase initialized');
  runApp(const MyApp()); //call constructor of MyApp,actulally runs the app,built it and start the app
}

class MyApp extends StatefulWidget { //stateful widget to manage the UI state, will redirect after login to admin account (e.g)
  const MyApp({super.key}); //constructor,like the blueprint of the class, instruction on how to create an object of this class.

  @override
  State<MyApp> createState() => _MyAppState(); // return MyAppState which contains the state and logic for this widget
}

class _MyAppState extends State<MyApp> {
  final RouteService _routeService = RouteService();
  String _initialRoute = '/'; // '/' is the first screen and we declare the '/' route as the login route

  @override
  void initState() { //
    super.initState();
    print(' MyApp: initState called');
    _determineInitialRoute();
  } 

  Future<void> _determineInitialRoute() async {
    print('MyApp: _determineInitialRoute called');
    try {
      final route = await _routeService.getInitialRoute();
      print(' MyApp: RouteService returned: $route');
      if (mounted) {
        print(' MyApp: Setting initialRoute to: $route');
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
    print(' MyApp: Building with initialRoute = $_initialRoute');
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
        print(' MyApp: onGenerateRoute called for: ${settings.name}');
        // Handle any additional routes
        return null;
      },
      onUnknownRoute: (settings) {
        print(' MyApp: Unknown route: ${settings.name}');
        return MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        );
      },
    );
  }
}