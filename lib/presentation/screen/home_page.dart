// lib/pages/home_page.dart - FINAL VERSION
import 'package:flutter/material.dart';
import '../../home/services/weather_service.dart';
import '../../home/services/flight_service.dart';
import '../../home/widgets/weather_card.dart';
import '../../home/widgets/hourly_forecast.dart';
import '../../home/widgets/daily_forecast.dart';
import '../../home/widgets/flight_card.dart';
import '../../home/widgets/bottom_nav_bar.dart';
import '../../home/models/weather_model.dart';
import '../../home/models/flight_model.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final WeatherService _weatherService = WeatherService();
  final FlightService _flightService = FlightService();
  
  bool _isLoading = true;
  String _error = '';
  WeatherData? _weatherData;  // FIXED: Added type
  List<Flight> _flights = []; // FIXED: Added type
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });
    
    try {
      final weather = await _weatherService.getWeatherData(); // No parameter needed
      final flights = await _flightService.getUpcomingFlights();
      
      setState(() {
        _weatherData = weather;
        _flights = flights;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load data: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paragliding Weather'),
        backgroundColor: Colors.blue[900],
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
            ? _buildErrorState()
            : _buildContent(),
      bottomNavigationBar: BottomNavBar(
        selectedIndex: 0,
        onItemTapped: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => FlightSchedulePage(),
              ),
            );
          }
        },
      ),
    );
  }
  
  Widget _buildContent() {
    // Add null check for _weatherData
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
            // Weather Card
            WeatherCard(weatherData: _weatherData!),
            const SizedBox(height: 24),
            
            // Hourly Forecast
            HourlyForecastWidget(hourly: _weatherData!.hourlyForecast),
            const SizedBox(height: 24),
            
            // Daily Forecast
            DailyForecastWidget(daily: _weatherData!.dailyForecast),
            const SizedBox(height: 24),
            
            // Upcoming Flight Section
            _buildFlightSection(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFlightSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Upcoming Flight',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FlightSchedulePage(),
                  ),
                );
              },
              child: const Text('See All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        
        _flights.isEmpty
            ? const Card(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: Text('No upcoming flights')),
                ),
              )
            : FlightCard(flight: _flights.first),
      ],
    );
  }
  
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            _error.isNotEmpty ? _error : 'No weather data available',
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
    );
  }
}

// ADD THIS CLASS AT THE BOTTOM OF THE FILE (temporary)
class FlightSchedulePage extends StatelessWidget {
  const FlightSchedulePage({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flight Schedule'),
        backgroundColor: Colors.blue[900],
      ),
      body: const Center(
        child: Text('Flight Schedule Page\n(Coming Soon)'),
      ),
    );
  }
}