import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/flight_event_service.dart';
import '../../../services/pilot_service.dart';
import '../../../services/equipment_service.dart';
import '../../../model/flight_event_model.dart';
import '../../../model/pilot_model.dart';
import '../../../model/equipment_model.dart';

class FlightEventDetailScreen extends StatefulWidget {
  final String eventId;

  const FlightEventDetailScreen({
    Key? key,
    required this.eventId,
  }) : super(key: key);

  @override
  State<FlightEventDetailScreen> createState() => _FlightEventDetailScreenState();
}

class _FlightEventDetailScreenState extends State<FlightEventDetailScreen> {
  final FlightEventService _flightEventService = FlightEventService();
  final PilotService _pilotService = PilotService();
  final EquipmentService _equipmentService = EquipmentService();

  FlightEventModel? _event;
  List<PilotModel> _availablePilots = [];
  List<EquipmentModel> _availableEquipment = [];
  bool _isLoading = true;

  final Map<String, bool> _safetyChecks = {
    'weather': false,
    'equipment': false,
    'pilot': false,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final event = await _flightEventService.getFlightEventById(widget.eventId);
      final pilots = await _pilotService.getActivePilots();
      final equipment = await _equipmentService.getActiveEquipment();

      setState(() {
        _event = event;
        _availablePilots = pilots;
        _availableEquipment = equipment;
        if (event?.safetyChecks != null) {
          _safetyChecks.addAll(event!.safetyChecks!);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveWeatherDecision(bool isSafe) async {
    try {
      _safetyChecks['weather'] = isSafe;
      await _flightEventService.updateSafetyChecks(
        eventId: widget.eventId,
        checks: _safetyChecks,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Weather marked as ${isSafe ? 'SAFE' : 'UNSAFE'}')),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _assignPilot(String? pilotId) async {
    if (pilotId == null) return;

    try {
      await _flightEventService.assignPilot(eventId: widget.eventId, pilotId: pilotId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pilot assigned successfully')));
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _assignEquipment(String? equipmentId) async {
    if (equipmentId == null || _event == null) return;
    final updated = [..._event!.assignedEquipmentIds];
    if (updated.contains(equipmentId)) return;
    updated.add(equipmentId);

    try {
      await _flightEventService.assignEquipment(eventId: widget.eventId, equipmentIds: updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Equipment assigned successfully')));
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _rescheduleEvent() async {
    if (_event == null) return;

    final dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(_event!.scheduledDate),
    );
    final reasonController = TextEditingController();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reschedule Flight Event'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dateController,
              decoration: const InputDecoration(labelText: 'New Date (YYYY-MM-DD)'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'Reason'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context, {
                'date': dateController.text,
                'reason': reasonController.text,
              });
            },
            child: const Text('Reschedule'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        final newDate = DateFormat('yyyy-MM-dd').parse(result['date']);
        await _flightEventService.markReschedulePendingCustomer(
          eventId: widget.eventId,
          newDate: newDate,
          reason: result['reason'],
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Moved to reschedule pending customer')),
        );
        _loadData();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _cancelEvent() async {
    final reasonController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Flight Event'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Cancellation Reason'),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
          TextButton(
            onPressed: () => Navigator.pop(context, reasonController.text),
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await _flightEventService.cancelFlightEvent(eventId: widget.eventId, reason: result);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Flight event cancelled')));
        _loadData();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Flight Event Details')),
        body: const Center(child: Text('Event not found')),
      );
    }

    final event = _event!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flight Event Details'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date: ${DateFormat('MMM dd, yyyy').format(event.scheduledDate)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Time: ${event.timeRange}'),
                    Text('Status: ${event.status.name}'),
                    Text('Customers: ${event.customerIds.length}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('WEATHER CHECK',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _saveWeatherDecision(true),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            child: const Text('MARK AS SAFE'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _saveWeatherDecision(false),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            child: const Text('MARK AS UNSAFE'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (event.status == FlightStatus.weatherUnsafe)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('WEATHER_UNSAFE',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _rescheduleEvent,
                              icon: const Icon(Icons.calendar_today),
                              label: const Text('RESCHEDULE'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _cancelEvent,
                              icon: const Icon(Icons.cancel),
                              label: const Text('CANCEL'),
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('READY FOR ASSIGNMENT',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: event.assignedPilotId,
                      decoration: const InputDecoration(
                        labelText: 'Select Pilot',
                        border: OutlineInputBorder(),
                      ),
                      items: _availablePilots
                          .map((pilot) => DropdownMenuItem(value: pilot.id, child: Text(pilot.name)))
                          .toList(),
                      onChanged: _assignPilot,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: null,
                      decoration: const InputDecoration(
                        labelText: 'Assign Equipment',
                        border: OutlineInputBorder(),
                      ),
                      items: _availableEquipment
                          .map((equipment) => DropdownMenuItem(
                                value: equipment.id,
                                child: Text('${equipment.name} (${equipment.type})'),
                              ))
                          .toList(),
                      onChanged: _assignEquipment,
                    ),
                    if (event.assignedEquipmentIds.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Assigned equipment: ${event.assignedEquipmentIds.length} item(s)'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: const Text('RESCHEDULE_PENDING_CUSTOMER'),
                subtitle: const Text('System waiting for customer accept/reject.'),
                trailing: event.status == FlightStatus.reschedulePendingCustomer
                    ? const Icon(Icons.hourglass_top, color: Colors.orange)
                    : const Icon(Icons.info_outline),
              ),
            ),
          ],
        ),
      ),
    );
  }
}