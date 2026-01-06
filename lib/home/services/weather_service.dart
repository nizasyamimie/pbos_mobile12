// lib/services/weather_service.dart - UPDATED VERSION
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_model.dart';
import '../utils/safety_decision_tree.dart';

class WeatherService {
  static const String apiKey = '532f6c4d5011d5728cd6435cd7eb4076';
  static const String baseUrl = 'https://api.openweathermap.org/data/2.5';
  
  WeatherData? _cachedWeather;
  
  // MAIN METHOD - Updated for Besut, Terengganu
  Future<WeatherData> getWeatherData() async {
    const String primaryLocation = 'Besut, MY';  // Your primary location
    const String displayLocation = 'Besut, Terengganu';  // What to show in UI
    
    // Check cache first (1 hour validity)
    if (_cachedWeather != null) {
      final hoursSinceUpdate = DateTime.now().difference(_cachedWeather!.fetchedAt).inHours;
      if (hoursSinceUpdate < 1) {
        return _cachedWeather!;
      }
    }
    
    try {
      // Try primary location (Besut)
      WeatherData? weatherData = await _tryLocation(primaryLocation, displayLocation);

      // If primary fails, try fallback (Kuala Terengganu)
      if (weatherData == null) {
        weatherData = await _tryFallbackLocation();
      }

      // If both API calls fail, use cached or mock data
      if (weatherData == null) {
        weatherData = await _getCachedOrMockData(displayLocation);
      }

      // Ensure we have a non-null WeatherData to cache and return
      final WeatherData result = weatherData ?? _getMockWeatherData();

      // Cache the data
      await _cacheWeatherData(result);
      _cachedWeather = result;

      return result;
    } catch (e) {
      // Last resort: return mock data
      return _getMockWeatherData();
    }
  }
  
  // Try to get weather for a specific location
  Future<WeatherData?> _tryLocation(String query, String displayName) async {
    try {
      // Fetch current weather
      final currentResponse = await http.get(
        Uri.parse('$baseUrl/weather?q=$query&appid=$apiKey&units=metric')
      ).timeout(Duration(seconds: 10));
      
      if (currentResponse.statusCode != 200) {
        return null;
      }
      
      final currentJson = json.decode(currentResponse.body);
      
      // Fetch 5-day forecast
      final forecastResponse = await http.get(
        Uri.parse('$baseUrl/forecast?q=$query&appid=$apiKey&units=metric')
      ).timeout(Duration(seconds: 10));
      
      final forecastJson = forecastResponse.statusCode == 200 
          ? json.decode(forecastResponse.body)
          : null;
      
      return _parseWeatherData(currentJson, forecastJson, displayName);
    } catch (e) {
      return null;
    }
  }
  
  // Try fallback location (Kuala Terengganu)
  Future<WeatherData?> _tryFallbackLocation() async {
    return await _tryLocation('Kuala Terengganu, MY', 'Kuala Terengganu, Malaysia');
  }
  
  // Get cached data or mock data
  Future<WeatherData> _getCachedOrMockData(String location) async {
    // Try to load cached data
    final cached = await _loadCachedWeatherData();
    if (cached != null) {
      return cached;
    }
    
    // Return mock data
    return _getMockWeatherData();
  }
  
  // Parse weather data from JSON
  WeatherData _parseWeatherData(
    Map<String, dynamic> currentJson,
    Map<String, dynamic>? forecastJson,
    String location
  ) {
    // Parse current weather
    final baseWeather = WeatherData.fromJson(currentJson, location);
    
    // Parse hourly forecast (next 6 hours)
    final List<HourlyForecast> hourly = [];
    if (forecastJson != null && forecastJson['list'] != null) {
      final now = DateTime.now();
      int count = 0;
      
      for (var item in forecastJson['list']) {
        if (count >= 6) break;
        
        final forecastTime = DateTime.fromMillisecondsSinceEpoch(item['dt'] * 1000);
        if (forecastTime.isAfter(now.subtract(Duration(hours: 1)))) {
          hourly.add(HourlyForecast(
            time: _formatHour(forecastTime),
            temperature: item['main']['temp'].toDouble(),
            condition: item['weather'][0]['main'],
          ));
          count++;
        }
      }
    }
    
    // Parse daily forecast (next 7 days)
    final List<DailyForecast> daily = [];
    if (forecastJson != null && forecastJson['list'] != null) {
      final Map<String, List<Map<String, dynamic>>> daysMap = {};
      final now = DateTime.now();
      
      for (var item in forecastJson['list']) {
        final date = DateTime.fromMillisecondsSinceEpoch(item['dt'] * 1000);
        final dayKey = '${date.year}-${date.month}-${date.day}';
        
        // Skip if date is before today
        if (date.isBefore(now.subtract(Duration(days: 1)))) continue;
        
        if (!daysMap.containsKey(dayKey)) {
          daysMap[dayKey] = [];
        }
        daysMap[dayKey]!.add(item);
      }
      
      // Sort dates and take first 7 days
      final sortedDays = daysMap.keys.toList()..sort();
      int dayCount = 0;
      
      for (var dayKey in sortedDays) {
        if (dayCount >= 7) break;
        
        final dayForecasts = daysMap[dayKey]!;
        final date = DateTime.fromMillisecondsSinceEpoch(dayForecasts.first['dt'] * 1000);
        
        // Calculate max/min temperature
        double maxTemp = dayForecasts.map((f) => f['main']['temp_max'].toDouble()).reduce((a, b) => a > b ? a : b);
        double minTemp = dayForecasts.map((f) => f['main']['temp_min'].toDouble()).reduce((a, b) => a < b ? a : b);
        
        // Get most common condition for the day
        final conditions = dayForecasts.map((f) => f['weather'][0]['main']).toList();
        final mostCommonCondition = _getMostCommonCondition(conditions);
        
        daily.add(DailyForecast(
          day: _formatDay(date),
          condition: mostCommonCondition,
          maxTemp: maxTemp,
          minTemp: minTemp,
        ));
        dayCount++;
      }
    }
    
    // Check safety using decision tree
    final isSafe = SafetyDecisionTree.isSafeToFly(
      windSpeed: baseWeather.windSpeed,
      visibility: baseWeather.visibility,
      condition: baseWeather.condition,
      humidity: baseWeather.humidity,
    );
    
    return WeatherData(
      location: location,
      temperature: baseWeather.temperature,
      condition: baseWeather.condition,
      windSpeed: baseWeather.windSpeed,
      pressure: baseWeather.pressure,
      humidity: baseWeather.humidity,
      visibility: baseWeather.visibility,
      isSafeToFly: isSafe,
      hourlyForecast: hourly.isNotEmpty ? hourly : _getMockHourlyForecast(),
      dailyForecast: daily.isNotEmpty ? daily : _getMockDailyForecast(),
      fetchedAt: DateTime.now(),
    );
  }
  
  // Helper method to get most common condition
  String _getMostCommonCondition(List<String> conditions) {
    final frequency = <String, int>{};
    for (var condition in conditions) {
      frequency[condition] = (frequency[condition] ?? 0) + 1;
    }
    
    return frequency.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }
  
  // Mock data for hourly forecast
  List<HourlyForecast> _getMockHourlyForecast() {
    final now = DateTime.now();
    final temps = [32.0, 33.0, 32.5, 32.0, 31.5, 30.0];
    final conditions = ['Partly Cloudy', 'Sunny', 'Sunny', 'Sunny', 'Partly Cloudy', 'Clear'];
    
    return List.generate(6, (index) {
      final hour = (now.hour + index) % 24;
      return HourlyForecast(
        time: index == 0 ? 'NOW' : _formatHour(DateTime(now.year, now.month, now.day, hour)),
        temperature: temps[index],
        condition: conditions[index],
      );
    });
  }
  
  // Mock data for daily forecast
  List<DailyForecast> _getMockDailyForecast() {
    final days = ['TODAY', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
    final conditions = ['Sunny', 'Partly Cloudy', 'Light Rain', 'Cloudy', 'Sunny', 'Sunny', 'Partly Cloudy'];
    final maxTemps = [33.0, 32.0, 31.0, 30.0, 32.0, 33.0, 32.0];
    final minTemps = [26.0, 26.0, 25.0, 25.0, 26.0, 26.0, 26.0];
    
    return List.generate(7, (index) => DailyForecast(
      day: days[index],
      condition: conditions[index],
      maxTemp: maxTemps[index],
      minTemp: minTemps[index],
    ));
  }
  
  // Mock weather data for when API fails
  WeatherData _getMockWeatherData() {
    return WeatherData(
      location: 'Besut, Terengganu',
      temperature: 32.0,
      condition: 'Partly Cloudy',
      windSpeed: 12.0,
      pressure: 1013,
      humidity: 65,
      visibility: 10000,
      isSafeToFly: true,
      hourlyForecast: _getMockHourlyForecast(),
      dailyForecast: _getMockDailyForecast(),
      fetchedAt: DateTime.now(),
    );
  }
  
  // Format time helpers
  String _formatHour(DateTime date) {
    final hour = date.hour;
    if (hour == 0) return '12AM';
    if (hour < 12) return '${hour}AM';
    if (hour == 12) return '12PM';
    return '${hour - 12}PM';
  }
  
  String _formatDay(DateTime date) {
    final now = DateTime.now();
    if (date.day == now.day && date.month == now.month && date.year == now.year) {
      return 'TODAY';
    }
    if (date.day == now.day + 1 && date.month == now.month && date.year == now.year) {
      return 'TOMORROW';
    }
    final days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return days[date.weekday - 1];
  }
  
  // Cache methods
  Future<void> _cacheWeatherData(WeatherData data) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheData = {
      'location': data.location,
      'temperature': data.temperature,
      'condition': data.condition,
      'windSpeed': data.windSpeed,
      'pressure': data.pressure,
      'humidity': data.humidity,
      'visibility': data.visibility,
      'isSafeToFly': data.isSafeToFly,
      'fetchedAt': data.fetchedAt.toIso8601String(),
    };
    await prefs.setString('weatherData', json.encode(cacheData));
  }
  
  Future<WeatherData?> _loadCachedWeatherData() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('weatherData');
    
    if (cached != null) {
      final data = json.decode(cached);
      return WeatherData(
        location: data['location'] ?? 'Besut, Terengganu',
        temperature: (data['temperature'] as num).toDouble(),
        condition: data['condition'] ?? 'Sunny',
        windSpeed: (data['windSpeed'] as num).toDouble(),
        pressure: data['pressure'] ?? 1013,
        humidity: data['humidity'] ?? 65,
        visibility: data['visibility'] ?? 10000,
        isSafeToFly: data['isSafeToFly'] ?? true,
        hourlyForecast: _getMockHourlyForecast(),
        dailyForecast: _getMockDailyForecast(),
        fetchedAt: DateTime.parse(data['fetchedAt']),
      );
    }
    return null;
  }
}