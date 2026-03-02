import '../services/booking_service.dart';
import '../services/slot_service.dart';
import '../services/flight_event_service.dart';
import '../services/auth_service.dart';
import '../model/booking_model.dart';
import '../model/slot_model.dart';

class BookingController {
  final BookingService bookingService;
  final SlotService slotService;
  final FlightEventService flightEventService;
  final AuthService authService;

  BookingController({
    required this.bookingService,
    required this.slotService,
    required this.flightEventService,
    required this.authService,
  });

  /// Approve booking: orchestrates booking approval + flight event creation
  Future<void> approveBooking(Booking booking, Slot slot) async {
    final user = authService.currentUser;
    if (user == null) throw Exception('No logged-in user');

    // 1. Approve booking in Firestore
    await bookingService.approveBooking(
      booking.id,
      user.uid,
      null, // barcodeUrl
    );

    // 2. Create flight event for approved booking
    await flightEventService.createFlightEvent(
      slotId: booking.slotId,
      bookingId: booking.id,
      scheduledDate: slot.date,
      timeRange: '${slot.startTime} - ${slot.endTime}',
      customerIds: [booking.userId],
    );
  }

  /// Reject booking: orchestrates booking rejection + slot update
  Future<void> rejectBooking(Booking booking, String reason) async {
    await bookingService.rejectBooking(booking.id, reason);
    await slotService.updateSlotStatus(booking.slotId, 'available');
  }
}