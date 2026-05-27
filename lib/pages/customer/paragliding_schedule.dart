import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../model/slot_model.dart';
import '../../services/slot_service.dart';
import '../../services/flight_event_service.dart';
import 'booking_screen.dart';

class ParaglidingScheduleScreen extends StatefulWidget {

  final bool isReschedule;
  final String? bookingId;
  final String? flightEventId;

  const ParaglidingScheduleScreen({
    Key? key,
    this.isReschedule = false,
    this.bookingId,
    this.flightEventId,
  }) : super(key: key);

  @override
  State<ParaglidingScheduleScreen> createState() =>
      _ParaglidingScheduleScreenState();
}

class _ParaglidingScheduleScreenState
    extends State<ParaglidingScheduleScreen> {
  late DateTime _selectedDate;
  late DateTime _focusedDate;
  final SlotService _slotService = SlotService();
  final FlightEventService _flightEventService =
      FlightEventService();
  List<Slot> _availableSlots = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate =
        DateTime(now.year, now.month, now.day);
    _focusedDate = _selectedDate;
    _loadAvailableSlots();
  }

  Future<void> _loadAvailableSlots() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final slots =
          await _slotService.getAvailableSlotsByDate(
              _selectedDate);
      setState(() {
        _availableSlots = slots;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load slots: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onDateSelected(
      DateTime selectedDate,
      DateTime focusedDate,
      ) {

    setState(() {
      _selectedDate = selectedDate;
      _focusedDate = focusedDate;
    });

    _loadAvailableSlots();
  }
  void _onSlotSelected(Slot slot) {
    if (widget.isReschedule) {
      _handleReschedule(slot);
    } else {
      _navigateToBooking(slot);
    }
  }

  void _navigateToBooking(Slot slot) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            BookingScreen(slot: slot),
      ),
    );
  }

  Future<void> _handleReschedule(
      Slot slot,
      ) async {
    final confirm =
    await showDialog<bool>(
      context: context,
      builder: (ctx) =>
          AlertDialog(
            title:
            const Text('Confirm Reschedule'),
            content: Text(
                'Reschedule to '
                    '${slot.startTime} - '
                    '${slot.endTime}?'),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pop(ctx, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
    );
    if (confirm != true) return;
    try {
      await _flightEventService
          .updateRescheduleSlot(
        bookingId:
        widget.bookingId!,
        flightEventId:
        widget.flightEventId!,
        newSlotId: slot.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
          Text('New slot selected. Flight moved to weather check.'),
          backgroundColor:
          Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
              'Failed to reschedule: $e'),
        ),
      );

    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isReschedule
              ? 'Select New Flight Date'
              : 'Paragliding Schedule',
        ),
        centerTitle: true,
        backgroundColor:
        const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding:
          const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 4,
                child: TableCalendar(
                  firstDay:
                  DateTime(2020, 1, 1),
                  lastDay:
                  DateTime(2030, 12, 31),
                  focusedDay:
                  _focusedDate,
                  selectedDayPredicate:
                      (day) {
                    return isSameDay(
                        _selectedDate,
                        day);
                  },
                  onDaySelected:
                  _onDateSelected,
                ),
              ),
              const SizedBox(height: 24),
              if (widget.isReschedule)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    'Choose a new available slot to complete your reschedule request.',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),
              Text(
                'Available Slots',
                style:
                const TextStyle(
                  fontSize: 18,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Text(_error!),
              if (_isLoading)
                const Center(
                  child:
                  CircularProgressIndicator(),
                ),
              if (!_isLoading &&
                  _availableSlots.isEmpty)
                const Center(
                  child: Text(
                      'No available slots'),
                ),
              if (!_isLoading &&
                  _availableSlots.isNotEmpty)
                ListView.builder(
                  shrinkWrap: true,
                  physics:
                  const NeverScrollableScrollPhysics(),
                  itemCount:
                  _availableSlots.length,
                  itemBuilder:
                      (context, index) {
                    final slot =
                    _availableSlots[index];
                    return SlotCard(
                      slot: slot,
                      onBook: () =>
                          _onSlotSelected(
                              slot),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SlotCard extends StatelessWidget {
  final Slot slot;
  final VoidCallback onBook;
  const SlotCard({
    Key? key,
    required this.slot,
    required this.onBook,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isAvailable =
        slot.isAvailable;
    return Card(
      margin:
      const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding:
        const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Text(
              '${slot.startTime} '
                  '- ${slot.endTime}',
              style:
              const TextStyle(
                fontWeight:
                FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child:
              ElevatedButton(
                onPressed:
                isAvailable
                    ? onBook
                    : null,
                child:
                Text(
                  isAvailable
                      ? 'Select Slot'
                      : 'Full',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}