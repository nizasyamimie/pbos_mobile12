// lib/widgets/daily_forecast.dart
import 'package:flutter/material.dart';
import '../models/weather_model.dart';

class DailyForecastWidget extends StatelessWidget {
  final List<DailyForecast> daily;
  final bool expanded;
  
  const DailyForecastWidget({
    super.key,
    required this.daily,
    this.expanded = false,
  });
  
  @override
  Widget build(BuildContext context) {
    final forecastToShow = expanded ? daily : daily.take(1).toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '7-DAY FORECAST',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (!expanded)
              TextButton(
                onPressed: () {
                  // Navigate to expanded view
                },
                child: const Text('SEE ALL'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: forecastToShow.map((day) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        day.day,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        day.condition,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        '${day.maxTemp.round()}°',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}