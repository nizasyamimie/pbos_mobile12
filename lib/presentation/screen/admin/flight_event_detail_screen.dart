import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/flight_event_service.dart';
import '../../../services/pilot_service.dart';
import '../../../home/models/flight_event_model.dart';
import '../../../home/models/pilot_model.dart';
import '../../../services/auth_service.dart';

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
  final AuthService _authService = AuthService();

  FlightEventModel? _event;
  List<PilotModel> _availablePilots = [];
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
      
      setState(() {
        _event = event;
        _availablePilots = pilots;
        if (event?.safetyChecks != null) {
          _safetyChecks.addAll(event!.safetyChecks!);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _performSafetyCheck() async {
    if (_event == null) return;

    final safeCount = _safetyChecks.values.where((v) => v).length;
    final safetyStatus = safeCount == 3 
        ? SafetyStatus.safe 
        : SafetyStatus.notSafe;

    try {
      await _flightEventService.performSafetyCheck(
        eventId: widget.eventId,
        safetyChecks: _safetyChecks,
        safetyStatus: safetyStatus,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            safetyStatus == SafetyStatus.safe
                ? 'Flight is SAFE'
                : 'Flight is NOT SAFE',
          ),
          backgroundColor: safetyStatus == SafetyStatus.safe
              ? Colors.green
              : Colors.red,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _assignPilot(String? pilotId) async {
    if (pilotId == null) return;

    try {
      await _flightEventService.assignPilot(
        eventId: widget.eventId,
        pilotId: pilotId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilot assigned successfully')),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _approveAndFinalize() async {
    if (_event == null) return;

    final user = _authService.currentUser;
    if (user == null) return;

    try {
      await _flightEventService.approveAndFinalizeFlightEvent(
        eventId: widget.eventId,
        adminId: user.uid,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Flight event approved and finalized')),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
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
              decoration: const InputDecoration(
                labelText: 'New Date (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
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
        await _flightEventService.rescheduleFlightEvent(
          eventId: widget.eventId,
          newDate: newDate,
          reason: result['reason'],
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flight event rescheduled')),
        );
        _loadData();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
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
          decoration: const InputDecoration(
            labelText: 'Cancellation Reason',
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
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await _flightEventService.cancelFlightEvent(
          eventId: widget.eventId,
          reason: result,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flight event cancelled')),
        );
        _loadData();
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

    if (_event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Flight Event Details')),
        body: const Center(child: Text('Event not found')),
      );
    }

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
            // Event Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date: ${DateFormat('MMM dd, yyyy').format(_event!.scheduledDate)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Time: ${_event!.timeRange}'),
                    Text('Status: ${_event!.status.name}'),
                    Text('Customers: ${_event!.customerIds.length}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Safety Checks
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Safety Checks',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      title: const Text('Weather Conditions'),
                      value: _safetyChecks['weather'],
                      onChanged: (value) {
                        setState(() {
                          _safetyChecks['weather'] = value ?? false;
                        });
                      },
                    ),
                    CheckboxListTile(
                      title: const Text('Equipment Availability'),
                      value: _safetyChecks['equipment'],
                      onChanged: (value) {
                        setState(() {
                          _safetyChecks['equipment'] = value ?? false;
                        });
                      },
                    ),
                    CheckboxListTile(
                      title: const Text('Pilot Availability'),
                      value: _safetyChecks['pilot'],
                      onChanged: (value) {
                        setState(() {
                          _safetyChecks['pilot'] = value ?? false;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    if (_event!.safetyStatus != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _event!.safetyStatus == SafetyStatus.safe
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Safety Status: ${_event!.safetyStatus!.name.toUpperCase()}',
                          style: TextStyle(
                            color: _event!.safetyStatus == SafetyStatus.safe
                                ? Colors.green.shade900
                                : Colors.red.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _performSafetyCheck,
                      child: const Text('Perform Safety Check'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Pilot Assignment
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assign Pilot',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _event!.assignedPilotId,
                      decoration: const InputDecoration(
                        labelText: 'Select Pilot',
                        border: OutlineInputBorder(),
                      ),
                      items: _availablePilots.map((pilot) {
                        return DropdownMenuItem(
                          value: pilot.id,
                          child: Text(pilot.name),
                        );
                      }).toList(),
                      onChanged: _assignPilot,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Actions
            if (_event!.status != FlightStatus.approved && _event!.isSafe && _event!.hasPilot)
              ElevatedButton.icon(
                onPressed: _approveAndFinalize,
                icon: const Icon(Icons.check),
                label: const Text('Approve and Finalize'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _rescheduleEvent,
                    icon: const Icon(Icons.calendar_today),
                    label: const Text('Reschedule'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _cancelEvent,
                    icon: const Icon(Icons.cancel),
                    label: const Text('Cancel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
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
