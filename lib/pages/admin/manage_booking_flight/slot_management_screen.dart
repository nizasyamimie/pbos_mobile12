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
    _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    _loadSlotsForDate(_selectedDate);
  }

  Future<void> _loadSlotsForDate(DateTime date) async {
    setState(() {
      _isLoading = true;
    });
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

  void _onDateSelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDate = selectedDay;
      _focusedDate = focusedDay;
    });
    _loadSlotsForDate(selectedDay);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Calendar Card - Fixed height like the reference
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TableCalendar(
                  firstDay: DateTime.now().subtract(const Duration(days: 365)),
                  lastDay: DateTime.now().add(const Duration(days: 365)),
                  focusedDay: _focusedDate,
                  selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
                  onDaySelected: _onDateSelected,
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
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
              const SizedBox(height: 24),
              
              // Slots Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '         Slots for Selected Date',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Slots List
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ),
                ),
              if (!_isLoading && _slots.isEmpty)
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.schedule_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No slots available',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _generateSlotsForDate,
                        icon: const Icon(Icons.add),
                        label: const Text('Generate Slots'),
                      ),
                    ],
                  ),
                ),
              if (!_isLoading && _slots.isNotEmpty)
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _slots.length,
                  itemBuilder: (context, index) {
                    final slot = _slots[index];
                    return AdminSlotCard(
                      slot: slot,
                      onEdit: () => _editSlot(slot),
                      onDelete: () => _showDeleteConfirmation(slot.id),
                      onViewBooking: slot.bookingId != null 
                          ? () => _navigateToBookingDetail(slot.bookingId!)
                          : null,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToBookingDetail(String bookingId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingDetailScreen(bookingId: bookingId),
      ),
    );
  }

  Future<void> _editSlot(Slot slot) async {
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
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class AdminSlotCard extends StatelessWidget {
  final Slot slot;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onViewBooking;

  const AdminSlotCard({
    Key? key,
    required this.slot,
    required this.onEdit,
    required this.onDelete,
    this.onViewBooking,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Slot Time & Status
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
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${slot.startTime} - ${slot.endTime}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (slot.bookingId != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'BOOKED',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Action Buttons
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  if (onViewBooking != null) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onViewBooking,
                        label: const Text('View'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete, size: 16),
                      label: const Text('Delete'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Edit Slot'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _startTimeController,
            decoration: const InputDecoration(labelText: 'Start Time (HH:MM)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _endTimeController,
            decoration: const InputDecoration(labelText: 'End Time (HH:MM)'),
          ),
          const SizedBox(height: 16),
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
        ElevatedButton(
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