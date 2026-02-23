// lib/widgets/hourly_forecast.dart
import 'package:flutter/material.dart';
import '../models/weather_model.dart';

class HourlyForecastWidget extends StatelessWidget {
  final List<HourlyForecast> hourly;
  
  const HourlyForecastWidget({super.key, required this.hourly});
  
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'HOURLY FORECAST',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: hourly.length,
            itemBuilder: (context, index) {
              final hour = hourly[index];
              return Container(
                width: 70,
                margin: EdgeInsets.only(right: index == hourly.length - 1 ? 0 : 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: index == 0 ? Colors.blue[50] : Colors.grey[50],
                  borderRadius: BorderRadius.circular(10),
                  border: index == 0 
                      ? Border.all(color: Colors.blue[200]!)
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      hour.time,
                      style: TextStyle(
                        fontWeight: index == 0 ? FontWeight.bold : FontWeight.normal,
                        color: index == 0 ? Colors.blue[800] : Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${hour.temperature.round()}°',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}