import 'package:flutter/material.dart';
import 'package:pbos_mobile/pages/pilot/pilot_equipment_tab.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/weather_screen.dart';
import 'pilotflightscreen.dart';
import 'pilot_equipment_tab.dart';
import 'pilot_equipment_group_detail_screen.dart';
import 'pilot_equipment_update_screen.dart';

class PilotFlightsScreen extends StatefulWidget {
  const PilotFlightsScreen({super.key});

  @override
  State<PilotFlightsScreen> createState() => _PilotFlightsScreenState();
}

class _PilotFlightsScreenState extends State<PilotFlightsScreen> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  Map<String, dynamic>? _userProfile;
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    PilotFlights(),
    PilotEquipmentTab(),
    WeatherScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final user = _authService.currentUser;
    if (user != null) {
      final profile = await _firestoreService.getUserProfile(user.uid);
      if (mounted) {
        setState(() {
          _userProfile = profile;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue.shade700),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 30, color: Colors.blue),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _userProfile?['name'] ?? 'Pilot',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _userProfile?['email'] ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: _handleLogout,
            ),
          ],
        ),
      ),
      body: Builder(
        builder: (context) => Stack(
          children: [
            _screens[_selectedIndex],
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: Colors.blue[900]!.withOpacity(0.85),
                radius: 20,
                child: IconButton(
                  icon: const Icon(Icons.person, color: Colors.white, size: 20),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 70,
          child: Row(
            children: [
              // My Flights
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedIndex = 0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.flight_takeoff,
                        color: _selectedIndex == 0
                            ? Colors.blue[900]
                            : Colors.grey[500],
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'My Flights',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: _selectedIndex == 0
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: _selectedIndex == 0
                              ? Colors.blue[900]
                              : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Equipment
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedIndex = 1),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.construction,
                        color: _selectedIndex == 1
                            ? Colors.blue[900]
                            : Colors.grey[500],
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Equipment',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: _selectedIndex == 1
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: _selectedIndex == 1
                              ? Colors.blue[900]
                              : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Weather
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedIndex = 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud,
                        color: _selectedIndex == 2
                            ? Colors.blue[900]
                            : Colors.grey[500],
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Weather',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: _selectedIndex == 2
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: _selectedIndex == 2
                              ? Colors.blue[900]
                              : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}