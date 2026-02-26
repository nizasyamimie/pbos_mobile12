import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../model/slot_model.dart';
import '../../../services/slot_service.dart';
import '../../customer/booking_screen.dart';

class CustomerSlotSelectionScreen extends StatefulWidget {
  const CustomerSlotSelectionScreen({Key? key}) : super(key: key);

  @override
  State<CustomerSlotSelectionScreen> createState() => _CustomerSlotSelectionScreenState();
}

class _CustomerSlotSelectionScreenState extends State<CustomerSlotSelectionScreen> {
  final SlotService _slotService = SlotService();
  late DateTime _selectedDate;
  late DateTime _focusedDate;
  List<Slot> _availableSlots = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _focusedDate = DateTime.now();
    _loadAvailableSlotsForDate(_selectedDate);
  }

  Future<void> _loadAvailableSlotsForDate(DateTime date) async {
    setState(() => _isLoading = true);
    try {
      final slots = await _slotService.getAvailableSlotsByDate(date);
      setState(() {
        _availableSlots = slots;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading slots: $e')),
      );
    }
  }

  void _bookSlot(Slot slot) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingScreen(slot: slot),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Time Slot'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 400, // Fixed height for calendar
            child: TableCalendar(
              firstDay: DateTime(2020, 1, 1),
              lastDay: DateTime(2030, 12, 31),
              focusedDay: _focusedDate,
              selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDate = selectedDay;
                  _focusedDate = focusedDay;
                });
                _loadAvailableSlotsForDate(selectedDay);
              },
              calendarStyle: const CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              enabledDayPredicate: (day) => !day.isBefore(DateTime.now().subtract(const Duration(days: 1))),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _availableSlots.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.event_busy, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            Text(
                              'No available slots for ${(_selectedDate.toString().split(' ')[0])}',
                              style: const TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _availableSlots.length,
                        itemBuilder: (context, index) {
                          final slot = _availableSlots[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            elevation: 4,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.access_time, color: Colors.green),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${slot.startTime} - ${slot.endTime}',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Booked: ${slot.booked} | Status: ${slot.status}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () => _bookSlot(slot),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                      child: const Text(
                                        'Book This Slot',
                                        style: TextStyle(fontSize: 16),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}