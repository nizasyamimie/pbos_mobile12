// lib/utils/safety_decision_tree.dart
class SafetyDecisionTree {
  static bool isSafeToFly({
    required double windSpeed, // km/h
    required int visibility, // meters
    required String condition,
    required int humidity,
  }) {
    // 1. Check wind speed (paragliding limits)
    if (windSpeed > 25) {
      return false; // Too windy for safe paragliding
    }
    
    // 2. Check visibility
    if (visibility < 5000) {
      return false; // Poor visibility
    }
    
    // 3. Check weather conditions
    final dangerousConditions = [
      'Thunderstorm',
      'Heavy Rain',
      'Squall',
      'Tornado',
      'Hurricane',
      'Storm',
    ];
    
    if (dangerousConditions.contains(condition)) {
      return false;
    }
    
    // 4. Check for rain/snow in condition description
    final lowerCondition = condition.toLowerCase();
    if (lowerCondition.contains('heavy') && 
        (lowerCondition.contains('rain') || lowerCondition.contains('snow'))) {
      return false;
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
    
    final dangerousConditions = ['Thunderstorm', 'Heavy Rain', 'Squall', 'Tornado'];
    if (dangerousConditions.contains(condition)) {
      return 'Dangerous weather: $condition';
    }
    
    return 'Conditions are suitable for flying';
  }
}