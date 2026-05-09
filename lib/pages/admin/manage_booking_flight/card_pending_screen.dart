import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/booking_service.dart';
import '../../../services/slot_service.dart';
import '../../../model/booking_model.dart';
import '../../../model/slot_model.dart';
import 'booking_detail_screen.dart';

class ManagePendingBookingsScreen extends StatefulWidget {
  const ManagePendingBookingsScreen({Key? key}) : super(key: key);

  @override
  State<ManagePendingBookingsScreen> createState() =>
      _ManagePendingBookingsScreenState();
}

class _ManagePendingBookingsScreenState
    extends State<ManagePendingBookingsScreen> {
  final BookingService _bookingService = BookingService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Booking>>(
      stream: _bookingService.getBookingsByStatusStream('pending_approval'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final bookings = snapshot.data ?? [];

        if (bookings.isEmpty) {
          return const Center(
            child: Text('No pending bookings for approval'),
          );
        }

        return ListView.builder(
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];
            return _BookingCard(
              booking: booking,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        BookingDetailScreen(bookingId: booking.id),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _BookingCard extends StatefulWidget {
  final Booking booking;
  final VoidCallback onTap;

  const _BookingCard({
    required this.booking,
    required this.onTap,
  });

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  final SlotService _slotService = SlotService();
  Slot? _slot;

  @override
  void initState() {
    super.initState();
    _loadSlot();
  }

  Future<void> _loadSlot() async {
    try {
      final slot = await _slotService.getSlotById(widget.booking.slotId);
      if (mounted) {
        setState(() => _slot = slot);
      }
    } catch (e) {
      // slot stays null, we handle it in the UI
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row — date + status badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _slot != null
                        ? DateFormat('MMM dd, yyyy').format(_slot!.date)
                        : 'Loading...',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'PENDING',
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Time from slot
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  const Text('1 Participant'),
                  Text(
                    _slot != null
                        ? '${_slot!.startTime} - ${_slot!.endTime}'
                        : 'Loading...',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // Customer name
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(widget.booking.name),
                ],
              ),
              const SizedBox(height: 4),
              // Participants
              // Submitted at
Row(
  children: [
    const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
    const SizedBox(width: 4),
    Text(
      'Submitted: ${DateFormat('MMM dd, yyyy, hh:mm a').format(widget.booking.createdAt.toDate())}',
      style: const TextStyle(color: Colors.grey),
    ),
  ],
),
              // Payment proof indicator
              if (widget.booking.paymentProofUrl != null) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 16),
                    SizedBox(width: 4),
                    Text(
                      'Payment Proof Submitted',
                      style: TextStyle(color: Colors.green),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
} 