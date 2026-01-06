// lib/services/flight_service.dart - FINAL VERSION
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/flight_model.dart';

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
        location: 'Kuala Terengganu',
      ),
    ];
  }
  
  // Firebase implementation (commented out for now)
  Future<List<Flight>> _getFlightsFromFirebase({String? userId}) async {
    try {
      Query query = _firestore
          .collection('flights')
          .where('date', isGreaterThanOrEqualTo: DateTime.now())
          .orderBy('date')
          .limit(5);
      
      // Add userId filter if provided
      if (userId != null && userId.isNotEmpty) {
        query = query.where('userId', isEqualTo: userId);
      }
      
      final snapshot = await query.get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Flight(
          id: doc.id,
          date: (data['date'] as Timestamp).toDate(),
          timeRange: data['timeRange'] ?? 'Time not set',
          status: data['status'] ?? 'PENDING',
          location: data['location'] ?? 'Location not set',
        );
      }).toList();
    } catch (e) {
      print('Firebase error: $e');
      return _getMockFlights(); // Fallback to mock data
    }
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
      print('Error adding flight: $e');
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
      print('Error updating flight: $e');
      throw Exception('Failed to update flight');
    }
  }
  
  // Optional: Delete a flight
  Future<void> deleteFlight(String flightId) async {
    try {
      await _firestore.collection('flights').doc(flightId).delete();
    } catch (e) {
      print('Error deleting flight: $e');
      throw Exception('Failed to delete flight');
    }
  }
}