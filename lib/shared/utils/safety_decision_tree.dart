// lib/utils/safety_decision_tree.dart
class SafetyDecisionTree {
  static bool isSafeToFly({
    required double windSpeed, // km/h
    required int visibility, // meters
    required String condition,
    required int humidity,
  }) {
    // 1. Check wind speed (paragliding limits)
    if (windSpeed < 3) {
      return false; // Wind too weak for safe launch
    }
    if (windSpeed > 25) {
      return false; // Too windy for safe paragliding
    }
    
    // 2. Check visibility
    if (visibility < 5000) {
      return false; // Poor visibility
    }
    
    // 3. Check weather conditions
    // Use keyword matching (case-insensitive) because API returns variants
    final lowerCondition = condition.toLowerCase();
    final dangerousKeywords = [
      'thunderstorm',
      'squall',
      'tornado',
      'hurricane',
      'storm',
      'rain',
      'drizzle',
      'snow',
      'sleet',
      'hail',
      'fog',
      'mist',
      'smoke',
      'haze',
    ];

    for (var kw in dangerousKeywords) {
      if (lowerCondition.contains(kw)) return false;
    }
    
    // 5. Optional: Check humidity (fog/mist risk)
    if (humidity > 90) {
      return false; // High risk of fog
    }
    
    // All checks passed
    return true;
  }
  
  static String getSafetyMessage({
    required double windSpeed,
    required int visibility,
    required String condition,
  }) {
    if (windSpeed > 25) {
      return 'Wind speed too high (${windSpeed.toStringAsFixed(1)} km/h)';
    }
    
    if (visibility < 5000) {
      return 'Poor visibility ($visibility meters)';
    }
    
    final lowerCondition = condition.toLowerCase();
    final dangerousKeywords = ['thunderstorm', 'squall', 'tornado', 'hurricane', 'storm', 'rain', 'drizzle', 'snow', 'fog', 'mist', 'hail'];
    for (var kw in dangerousKeywords) {
      if (lowerCondition.contains(kw)) return 'Dangerous weather: $condition';
    }
    
    return 'Conditions are suitable for flying';
  }
}