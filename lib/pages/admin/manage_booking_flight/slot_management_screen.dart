import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../model/slot_model.dart';
import '../../../services/slot_service.dart';
import 'booking_detail_screen.dart';

class AdminSlotManagementScreen extends StatefulWidget {
  const AdminSlotManagementScreen({Key? key}) : super(key: key);

  @override
  State<AdminSlotManagementScreen> createState() => _AdminSlotManagementScreenState();
}

class _AdminSlotManagementScreenState extends State<AdminSlotManagementScreen> {
  final SlotService _slotService = SlotService();
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDate = DateTime.now();
  List<Slot> _slots = [];
  bool _isLoading = false;

  // Template for auto-generation
  final List<Map<String, dynamic>> _defaultTemplate = [
    {'startTime': '09:00', 'endTime': '09:30'},
    {'startTime': '09:30', 'endTime': '10:00'},
    {'startTime': '10:30', 'endTime': '11:00'},
    {'startTime': '11:00', 'endTime': '11:30'},
    {'startTime': '11:30', 'endTime': '12:00'},
    {'startTime': '12:00', 'endTime': '12:30'},
    {'startTime': '17:00', 'endTime': '17:30'},
    {'startTime': '17:30', 'endTime': '18:00'},
    {'startTime': '18:00', 'endTime': '18:30'},
  ];

  @override
  void initState() {
    super.initState();
    _loadSlotsForDate(_selectedDate);
  }

  Future<void> _loadSlotsForDate(DateTime date) async {
    setState(() => _isLoading = true);
    try {
      final slots = await _slotService.getSlotsByDate(date);
      setState(() {
        _slots = slots;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading slots: $e')),
      );
    }
  }

  Future<void> _generateSlotsForDate() async {
    try {
      await _slotService.generateSlotsForDate(_selectedDate, _defaultTemplate);
      _loadSlotsForDate(_selectedDate);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Slots generated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating slots: $e')),
      );
    }
  }

  Future<void> _deleteSlot(String slotId) async {
    try {
      await _slotService.deleteSlot(slotId);
      _loadSlotsForDate(_selectedDate);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Slot deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting slot: $e')),
      );
    }
  }

  Future<void> _editSlot(Slot slot) async {
    // Show dialog to edit slot
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => EditSlotDialog(slot: slot),
    );

    if (result != null) {
      try {
        await _slotService.updateSlot(slot.id, result);
        _loadSlotsForDate(_selectedDate);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Slot updated successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating slot: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Slot Management'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _generateSlotsForDate,
            tooltip: 'Generate slots for selected date',
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 400,
            child: TableCalendar(
            firstDay: DateTime.now().subtract(const Duration(days: 365)),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: _focusedDate,
            selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDate = selectedDay;
                _focusedDate = focusedDay;
              });
              _loadSlotsForDate(selectedDay);
            },
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
            ),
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
          ),
        ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _slots.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('No slots for selected date'),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _generateSlotsForDate,
                              child: const Text('Generate Slots'),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _slots.length,
                        itemBuilder: (context, index) {
                          final slot = _slots[index];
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
                                      Icon(
                                        Icons.access_time,
                                        color: slot.bookingId != null 
                                            ? Colors.orange 
                                            : slot.isAvailable 
                                                ? Colors.green 
                                                : Colors.red,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${slot.startTime} - ${slot.endTime}',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (slot.bookingId != null) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'BOOKED',
                                            style: TextStyle(
                                              color: Colors.orange,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Booked: ${slot.booked}${slot.bookingId != null ? ' (Booked)' : ''} | Status: ${slot.status}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: Row(
                                      children: [
                                        if (slot.bookingId != null) ...[
                                          Expanded(
                                            child: ElevatedButton(
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => BookingDetailScreen(
                                                      bookingId: slot.bookingId!,
                                                    ),
                                                  ),
                                                );
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.green,
                                                padding: const EdgeInsets.symmetric(vertical: 12),
                                              ),
                                              child: const Text(
                                                'View Booking',
                                                style: TextStyle(fontSize: 16),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () => _editSlot(slot),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              padding: const EdgeInsets.symmetric(vertical: 12),
                                            ),
                                            child: const Text(
                                              'Edit',
                                              style: TextStyle(fontSize: 16),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () => _showDeleteConfirmation(slot.id),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.red,
                                              padding: const EdgeInsets.symmetric(vertical: 12),
                                            ),
                                            child: const Text(
                                              'Delete',
                                              style: TextStyle(fontSize: 16),
                                            ),
                                          ),
                                        ),
                                      ],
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

  void _showDeleteConfirmation(String slotId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Slot'),
        content: const Text('Are you sure you want to delete this slot?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteSlot(slotId);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class EditSlotDialog extends StatefulWidget {
  final Slot slot;

  const EditSlotDialog({Key? key, required this.slot}) : super(key: key);

  @override
  State<EditSlotDialog> createState() => _EditSlotDialogState();
}

class _EditSlotDialogState extends State<EditSlotDialog> {
  late TextEditingController _startTimeController;
  late TextEditingController _endTimeController;
  late TextEditingController _capacityController;
  late String _status;

  @override
  void initState() {
    super.initState();
    _startTimeController = TextEditingController(text: widget.slot.startTime);
    _endTimeController = TextEditingController(text: widget.slot.endTime);
    _status = widget.slot.status;
  }

  @override
  void dispose() {
    _startTimeController.dispose();
    _endTimeController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Slot'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _startTimeController,
            decoration: const InputDecoration(labelText: 'Start Time (HH:MM)'),
          ),
          TextField(
            controller: _endTimeController,
            decoration: const InputDecoration(labelText: 'End Time (HH:MM)'),
          ),
          TextField(
            controller: _capacityController,
            decoration: const InputDecoration(labelText: 'Capacity'),
            keyboardType: TextInputType.number,
          ),
          DropdownButtonFormField<String>(
            value: _status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: ['available', 'pending', 'unavailable']
                .map((status) => DropdownMenuItem(
                      value: status,
                      child: Text(status),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _status = value!),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final updates = {
              'startTime': _startTimeController.text,
              'endTime': _endTimeController.text,
              'status': _status,
            };
            Navigator.of(context).pop(updates);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}