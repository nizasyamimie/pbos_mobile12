// lib/presentation/screen/weather_screen.dart
import 'package:flutter/material.dart';
import '../../shared/services/weather_service.dart';
import '../../shared/widgets/weather_card.dart';
import '../../shared/widgets/hourly_forecast.dart';
import '../../shared/widgets/daily_forecast.dart';
import '../../shared/models/weather_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({Key? key}) : super(key: key);
  
  @override
  _WeatherScreenState createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final WeatherService _weatherService = WeatherService();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  
  bool _isLoading = true;
  String _error = '';
  WeatherData? _weatherData;
  Map<String, dynamic>? _userProfile;
  
  @override
  void initState() {
    super.initState();
    _loadData();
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
  
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });
    
    try {
      final weather = await _weatherService.getWeatherData();
      setState(() {
        _weatherData = weather;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load weather data: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  @override
  @override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: const Color(0xFFF5F6FA),
    body: CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 90,
          pinned: true,
          elevation: 0,
          backgroundColor: const Color(0xFF1A237E),
          iconTheme: const IconThemeData(color: Colors.white),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Weather',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Current conditions and forecast',
                        style: TextStyle(color: Colors.white60, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            titlePadding: const EdgeInsets.only(left: 20, bottom: 14),
          ),
        ),
        if (_isLoading)
          const SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF3D5AFE), strokeWidth: 2.5),
            ),
          )
        else if (_error.isNotEmpty)
          SliverFillRemaining(child: _buildErrorState())
        else
          SliverToBoxAdapter(child: _buildWeatherContent()),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: _loadData,
      backgroundColor: const Color(0xFF1A237E),
      child: const Icon(Icons.refresh_rounded, color: Colors.white),
    ),
  );
}
  
  Widget _buildWeatherContent() {
    if (_weatherData == null) {
      return _buildErrorState();
    }
    
    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeSection(),
            const SizedBox(height: 20),
            
            WeatherCard(weatherData: _weatherData!),
            const SizedBox(height: 24),
            
            HourlyForecastWidget(hourly: _weatherData!.hourlyForecast),
            const SizedBox(height: 24),
            
            DailyForecastWidget(daily: _weatherData!.dailyForecast),
            const SizedBox(height: 24),
            
            _buildWeatherTips(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildWelcomeSection() {
    final user = _authService.currentUser;
    final userName = _userProfile?['name'] ?? user?.displayName ?? 'Customer';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.blue[900],
            child: Text(
              userName[0].toUpperCase(),
              style: const TextStyle(
                fontSize: 24,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paragliding Weather',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Perfect conditions for your next flight, $userName!',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildWeatherTips() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weather Tips for Paragliding',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• Wind speed: 5-25 km/h is ideal\n'
            '• Clear skies with minimal clouds\n'
            '• Temperature: 15-30°C comfortable\n'
            '• Avoid flying in rain or thunderstorms',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _error.isNotEmpty ? _error : 'Unable to load weather data',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}