import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/booking_service.dart';
import '../../../services/flight_event_service.dart';
import '../../../services/slot_service.dart';
import '../../../model/booking_model.dart';
import '../../../model/slot_model.dart';
import '../../../services/auth_service.dart';
import '../../../controller/booking_controller.dart';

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
  late final BookingController _controller;

  Booking? _booking;
  Slot? _slot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = BookingController(
      bookingService: BookingService(),
      slotService: SlotService(),
      flightEventService: FlightEventService(),
      authService: AuthService(),
    );
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final booking = await _controller.bookingService.getBookingById(widget.bookingId);
      if (booking != null) {
        final slot = await _controller.slotService.getSlotById(booking.slotId);
        setState(() {
          _booking = booking;
          _slot = slot;
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error loading booking: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveBooking() async {
    if (_booking == null || _slot == null) return;
    try {
      await _controller.approveBooking(_booking!, _slot!);
      if (!mounted) return;
      _showSnackBar('Booking approved successfully');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: $e');
    }
  }

  Future<void> _rejectBooking() async {
    if (_booking == null) return;

    final reason = await _showRejectionDialog();
    if (reason == null || reason.isEmpty) return;

    try {
      await _controller.rejectBooking(_booking!, reason);
      if (!mounted) return;
      _showSnackBar('Booking rejected');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: $e');
    }
  }

  Future<String?> _showRejectionDialog() {
    final reasonController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Booking'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Rejection Reason'),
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
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
            _buildBookingInfoCard(),
            const SizedBox(height: 16),
            if (_booking!.paymentProofUrl != null) _buildPaymentProofCard(),
            const SizedBox(height: 16),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Booking Date: ${DateFormat('MMM dd, yyyy').format(_booking!.createdAt.toDate())}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentProofCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Proof',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Image.network(_booking!.paymentProofUrl!),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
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
    );
  }
}