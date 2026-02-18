import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/booking_service.dart';
import '../../../services/flight_event_service.dart';
import '../../../services/slot_service.dart';
import '../../../home/models/booking_model.dart';
import '../../../home/models/slot_model.dart';
import '../../../services/auth_service.dart';

class BookingDetailScreen extends StatefulWidget {
  final String bookingId;

  const BookingDetailScreen({
    Key? key,
    required this.bookingId,
  }) : super(key: key);

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  final BookingService _bookingService = BookingService();
  final FlightEventService _flightEventService = FlightEventService();
  final SlotService _slotService = SlotService();
  final AuthService _authService = AuthService();

  Booking? _booking;
  Slot? _slot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final booking = await _bookingService.getBookingById(widget.bookingId);
      if (booking != null) {
        final slot = await _slotService.getSlotById(booking.slotId);
        setState(() {
          _booking = booking;
          _slot = slot;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveBooking() async {
    if (_booking == null || _slot == null) return;

    final user = _authService.currentUser;
    if (user == null) return;

    try {
      // Approve the booking
      await _bookingService.approveBooking(
        _booking!.id,
        user.uid,
        null, // barcodeUrl
      );

      // Create flight event with approved status
      await _flightEventService.createFlightEvent(
        slotId: _booking!.slotId,
        bookingId: _booking!.id,
        scheduledDate: _slot!.date,
        timeRange: '${_slot!.startTime} - ${_slot!.endTime}',
        customerIds: [_booking!.userId], // Add customer ID
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking approved successfully')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _rejectBooking() async {
    final reasonController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Booking'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, reasonController.text),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await _bookingService.rejectBooking(
          _booking!.id,
          result,
        );

        // Make slot available again
        await _slotService.updateSlotStatus(_booking!.slotId, 'available');

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking rejected')),
        );
        Navigator.pop(context);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking Details')),
        body: const Center(child: Text('Booking not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Details'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Booking Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booking Date: ${DateFormat('MMM dd, yyyy').format(_booking!.createdAt.toDate())}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_slot != null) ...[
                      Text('Scheduled Date: ${DateFormat('MMM dd, yyyy').format(_slot!.date)}'),
                      Text('Time: ${_slot!.startTime} - ${_slot!.endTime}'),
                    ],
                    Text('Status: ${_booking!.status}'),
                    Text('Customer: ${_booking!.name}'),
                    Text('Email: ${_booking!.email}'),
                    Text('Phone: ${_booking!.phone}'),
                    Text('Participants: ${_booking!.participants}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Payment Proof
            if (_booking!.paymentProofUrl != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Payment Proof',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Image.network(_booking!.paymentProofUrl!),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // Actions
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _approveBooking,
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _rejectBooking,
                    icon: const Icon(Icons.cancel),
                    label: const Text('Reject'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}