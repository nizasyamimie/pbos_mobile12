// lib/models/weather_model.dart
class WeatherData {
  final String location;
  final double temperature;
  final String condition;
  final double windSpeed; // km/h
  final int pressure;
  final int humidity;
  final int visibility;
  final bool isSafeToFly;
  final List<HourlyForecast> hourlyForecast;
  final List<DailyForecast> dailyForecast;
  final DateTime fetchedAt;

  WeatherData({
    required this.location,
    required this.temperature,
    required this.condition,
    required this.windSpeed,
    required this.pressure,
    required this.humidity,
    required this.visibility,
    required this.isSafeToFly,
    required this.hourlyForecast,
    required this.dailyForecast,
    required this.fetchedAt,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json, String location) {
    return WeatherData(
      location: location,
      temperature: json['main']['temp'].toDouble(),
      condition: json['weather'][0]['main'],
      windSpeed: json['wind']['speed'] * 3.6, // Convert m/s to km/h
      pressure: json['main']['pressure'],
      humidity: json['main']['humidity'],
      visibility: json['visibility'] ?? 10000,
      isSafeToFly: true, // Will be calculated separately
      hourlyForecast: [],
      dailyForecast: [],
      fetchedAt: DateTime.now(),
    );
  }
}

class HourlyForecast {
  final String time;
  final double temperature;
  final String condition;
  
  HourlyForecast({
    required this.time,
    required this.temperature,
    required this.condition,
  });
}

class DailyForecast {
  final String day;
  final String condition;
  final double maxTemp;
  final double minTemp;
  
  DailyForecast({
    required this.day,
    required this.condition,
    required this.maxTemp,
    required this.minTemp,
  });
}