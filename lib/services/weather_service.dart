import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherService {
  final String apiKey;

  WeatherService({required this.apiKey});

  /// Fetch weather data using OpenWeather One Call API (lat, lon)
  /// Returns decoded JSON map or throws on error.
  Future<Map<String, dynamic>> fetchWeather({
    required double lat,
    required double lon,
    String units = 'metric',
    String lang = 'en',
  }) async {
    if (apiKey.isEmpty) throw Exception('OpenWeather API key not provided');

    final uri = Uri.https('api.openweathermap.org', '/data/2.5/onecall', {
      'lat': lat.toString(),
      'lon': lon.toString(),
      'units': units,
      'lang': lang,
      'exclude': 'minutely,alerts',
      'appid': apiKey,
    });

    final res = await http.get(uri);
    if (res.statusCode != 200) throw Exception('Failed to fetch weather: ${res.statusCode}');
    return json.decode(res.body) as Map<String, dynamic>;
  }
}
