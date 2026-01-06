// lib/widgets/weather_card.dart
import 'package:flutter/material.dart';
import '../models/weather_model.dart';

class WeatherCard extends StatelessWidget {
  final WeatherData weatherData;
  
  const WeatherCard({super.key, required this.weatherData});
  
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Location
            Text(
              weatherData.location,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            
            // Temperature and Condition
            Center(
              child: Column(
                children: [
                  Text(
                    '${weatherData.temperature.round()}°',
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    weatherData.condition,
                    style: const TextStyle(
                      fontSize: 20,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Safe to Fly Badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  color: weatherData.isSafeToFly ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  weatherData.isSafeToFly ? 'Safe to Fly' : 'Not Safe to Fly',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Weather Metrics
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildWeatherMetric(
                  label: 'Wind',
                  value: '${weatherData.windSpeed.toStringAsFixed(1)} km/h',
                  icon: Icons.air,
                ),
                _buildWeatherMetric(
                  label: 'Pressure',
                  value: '${weatherData.pressure} hPa',
                  icon: Icons.speed,
                ),
                _buildWeatherMetric(
                  label: 'Humidity',
                  value: '${weatherData.humidity}%',
                  icon: Icons.water_drop,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildWeatherMetric({required String label, required String value, required IconData icon}) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Colors.blue),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}