// lib/services/flight_service.dart - FINAL VERSION
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../model/flight_model.dart';

class FlightService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Get upcoming flights - returns List<Flight> (no userId parameter for now)
  Future<List<Flight>> getUpcomingFlights() async {
    try {
      // For now, return mock data (working without Firebase setup)
      // Uncomment Firebase code below when you set up Firebase
      return _getMockFlights();
      
      // When ready for Firebase, uncomment this:
      // return await _getFlightsFromFirebase();
    } catch (e) {
      // If there's an error, return mock data as fallback
      return _getMockFlights();
    }
  }
  
  // Mock flights data (for development)
  List<Flight> _getMockFlights() {
    return [
      Flight(
        id: '1',
        date: DateTime(2026, 1, 26), // 26 January 2026
        timeRange: '9:00 A.M - 9:30 A.M',
        status: 'CONFIRMED',
        location: 'Besut, Terengganu',
      ),
      Flight(
        id: '2',
        date: DateTime(2026, 2, 15), // 15 February 2026
        timeRange: '2:00 P.M - 3:00 P.M',
        status: 'PENDING',
        location: 'Besut, Terengganu',
      ),
    ];
  }
    
  // Optional: Add a new flight to Firebase
  Future<void> addFlight(Flight flight) async {
    try {
      await _firestore.collection('flights').add({
        'date': Timestamp.fromDate(flight.date),
        'timeRange': flight.timeRange,
        'status': flight.status,
        'location': flight.location,
        'createdAt': FieldValue.serverTimestamp(),
        // Add userId when you have authentication:
        // 'userId': userId,
      });
    } catch (e) {
      // TODO: Implement proper logging
      throw Exception('Failed to add flight');
    }
  }
  
  // Optional: Update flight status
  Future<void> updateFlightStatus(String flightId, String newStatus) async {
    try {
      await _firestore.collection('flights').doc(flightId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // TODO: Implement proper logging
      throw Exception('Failed to update flight');
    }
  }
  
  // Optional: Delete a flight
  Future<void> deleteFlight(String flightId) async {
    try {
      await _firestore.collection('flights').doc(flightId).delete();
    } catch (e) {
      // TODO: Implement proper logging
      throw Exception('Failed to delete flight');
    }
  }
}