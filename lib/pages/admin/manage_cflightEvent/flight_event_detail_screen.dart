import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/booking_action_service.dart';
import '../../../services/flight_event_service.dart';
import '../../../services/pilot_service.dart';
import '../../../services/equipment_group_service.dart';
import '../../../model/flight_event_model.dart';
import '../../../model/pilot_model.dart';
import '../../../model/equipment_group_model.dart';
import '../../../shared/models/weather_model.dart';
import '../../../shared/services/weather_service.dart';
import '../../../shared/utils/safety_decision_tree.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
  final BookingActionService _bookingActionService = BookingActionService();
  final FlightEventService _flightEventService = FlightEventService();
  final PilotService _pilotService = PilotService();
  final EquipmentGroupService _equipmentGroupService = EquipmentGroupService();
  final WeatherService _weatherService = WeatherService();

  FlightEventModel? _event;
  List<PilotModel> _availablePilots = [];
  List<EquipmentGroupModel> _availableEquipment = [];

  bool _isLoading = true;
  bool _isWeatherChecking = false;
  WeatherData? _autoWeatherData;

  // Weather input controllers for manual override
  final _windSpeedController = TextEditingController();
  final _visibilityController = TextEditingController();
  final _conditionController = TextEditingController();
  final _humidityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _windSpeedController.dispose();
    _visibilityController.dispose();
    _conditionController.dispose();
    _humidityController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final eventFuture     = _flightEventService.getFlightEventById(widget.eventId);
      final pilotsFuture    = _pilotService.getActivePilots();
      final equipmentFuture = _equipmentGroupService.getAllGroups().first;

      final event     = await eventFuture;
      final pilots    = await pilotsFuture;
      final equipment = await equipmentFuture;

      if (!mounted) return;
      setState(() {
        _event              = event;
        _availablePilots    = pilots;
        _availableEquipment = equipment;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }

    if (mounted && _event?.status == FlightStatus.weatherCheck) {
      await _autoCheckWeather();
    }
  }

  // ── Auto weather check using WeatherService ─────────────────────────────

  Future<void> _autoCheckWeather() async {
    if (_event == null || _event!.status != FlightStatus.weatherCheck) return;

    setState(() {
      _isWeatherChecking = true;
      _autoWeatherData = null;
    });

    try {
      final weatherData = await _weatherService.getWeatherData();

      if (!mounted) return;
      setState(() {
        _autoWeatherData = weatherData;
        // Pre-fill manual fields with auto data so the user can tweak if needed
        _windSpeedController.text = weatherData.windSpeed.toStringAsFixed(1);
        _visibilityController.text = weatherData.visibility.toString();
        _conditionController.text = weatherData.condition;
        _humidityController.text = weatherData.humidity.toString();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Auto weather fetch failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isWeatherChecking = false);
    }
  }

  // ── Manual weather check using SafetyDecisionTree ───────────────────────

  Future<void> _submitWeatherCheck() async {
    final windSpeed  = double.tryParse(_windSpeedController.text);
    final visibility = int.tryParse(_visibilityController.text);
    final condition  = _conditionController.text.trim();
    final humidity   = int.tryParse(_humidityController.text);

    if (windSpeed == null || visibility == null || condition.isEmpty || humidity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all weather fields')),
      );
      return;
    }

    final isSafe = SafetyDecisionTree.isSafeToFly(
      windSpeed:  windSpeed,
      visibility: visibility,
      condition:  condition,
      humidity:   humidity,
    );

    final message = SafetyDecisionTree.getSafetyMessage(
      windSpeed:  windSpeed,
      visibility: visibility,
      condition:  condition,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isSafe ? '✅ Safe to Fly' : '⚠️ Not Safe to Fly'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isSafe ? Colors.green : Colors.red,
            ),
            child: Text(isSafe ? 'Mark as SAFE' : 'Mark as UNSAFE'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _flightEventService.updateSafetyChecks(
        eventId: widget.eventId,
        checks:  {'weather': isSafe},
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

  // ── Pilot assignment ────────────────────────────────────────────────────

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

  // ── Confirm flight (readyForFlight → approved) ──────────────────────────

  Future<void> _confirmFlight() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Flight'),
        content: const Text(
          'Pilot and equipment are assigned. Confirm this flight is ready to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Confirm Flight'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _flightEventService.updateFlightStatus(
        eventId: widget.eventId,
        status:  FlightStatus.readyForFlight,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Flight confirmed and approved')));
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // ── Reschedule ──────────────────────────────────────────────────────────

  Future<void> _rescheduleEvent() async {
    if (_event == null) return;

    final reasonController = TextEditingController();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request Customer Reschedule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for reschedule',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, {'reason': reasonController.text}),
            child: const Text('Send Request'),
          ),
        ],
      ),
    );

    if (result != null) {
      final reason = (result['reason'] as String?)?.trim() ?? '';
      if (reason.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please provide a reason for the reschedule request.')),
        );
        return;
      }

      try {
        final event = _event;
        if (event == null || event.customerIds.isEmpty) {
          throw Exception('Event data is missing or customer information is unavailable.');
        }

        final currentUser = FirebaseAuth.instance.currentUser;
        final adminId = currentUser?.uid;
        if (adminId == null) {
          throw Exception('Admin user is not authenticated.');
        }

        await _bookingActionService.createAdminRequestedRescheduleAction(
          flightEventId: widget.eventId,
          bookingId: event.bookingId,
          customerId: event.customerIds.first,
          adminId: adminId,
          rescheduleReason: reason,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reschedule request sent to customer')),
        );
        _loadData();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // ── Cancel ──────────────────────────────────────────────────────────────

  Future<void> _cancelEvent() async {
    final event = _event;
    if (event == null) return;

    final reasonController = TextEditingController();

    try {
      final reason = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Cancel Flight Event'),
          content: TextField(
            controller: reasonController,
            decoration: const InputDecoration(
              labelText: 'Cancellation Reason',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Back')),
            ElevatedButton(
              onPressed: () {
                final value = reasonController.text.trim();
                if (value.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a cancellation reason.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Confirm Cancel'),
            ),
          ],
        ),
      );

      if (reason == null || reason.isEmpty) return;

      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        final adminId = currentUser?.uid;
        if (adminId == null) {
          throw Exception('Admin user is not authenticated.');
        }

        if (event.customerIds.isEmpty) {
          throw Exception('Event data is missing customer information.');
        }

        await _bookingActionService.createAdminCancellationAction(
          flightEventId: widget.eventId,
          bookingId: event.bookingId,
          customerId: event.customerIds.first,
          adminId: adminId,
          cancellationReason: reason,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cancellation request sent to customer for confirmation'),
          ),
        );
        _loadData();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      reasonController.dispose();
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────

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
            _SummaryCard(event: event),
            const SizedBox(height: 16),

            if (event.status == FlightStatus.weatherCheck) ...[
              _WeatherCheckCard(
                autoWeatherData:      _autoWeatherData,
                isChecking:           _isWeatherChecking,
                onRefresh:            _autoCheckWeather,
                windSpeedController:  _windSpeedController,
                visibilityController: _visibilityController,
                conditionController:  _conditionController,
                humidityController:   _humidityController,
                onSubmit:             _submitWeatherCheck,
              ),
              const SizedBox(height: 16),
            ],

            if (event.status == FlightStatus.weatherUnsafe) ...[
              _WeatherUnsafeCard(
                hasCancellationRequest: event.currentCancelActionId != null,
                onReschedule: _rescheduleEvent,
                onCancel: _cancelEvent,
              ),
              const SizedBox(height: 16),
            ],

            if (event.status == FlightStatus.readyForAssignment) ...[
              _AssignmentCard(
                event:              event,
                availablePilots:    _availablePilots,
                availableEquipment: _availableEquipment,
                onAssignPilot:      _assignPilot,
                onAssignEquipment:  _assignEquipment,
              ),
              const SizedBox(height: 16),
            ],

            if (event.status == FlightStatus.readyForFlight) ...[
              _ReadyForFlightCard(
                event:     event,
                onConfirm: _confirmFlight,
              ),
              const SizedBox(height: 16),
            ],

            if (event.status == FlightStatus.reschedulePendingCustomer) ...[
              _ReschedulePendingCard(event: event),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ─────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final FlightEventModel event;
  const _SummaryCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('MMM dd, yyyy').format(event.scheduledDate),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                _StatusBadge(status: event.status),
              ],
            ),
            const Divider(height: 20),
            _InfoRow(icon: Icons.access_time, label: 'Time',      value: event.timeRange),
            _InfoRow(icon: Icons.people,      label: 'Customers', value: '${event.customerIds.length}'),
            if (event.hasPilot)
              const _InfoRow(icon: Icons.flight_takeoff, label: 'Pilot', value: 'Assigned'),
            if (event.hasEquipment)
              _InfoRow(
                icon:  Icons.build,
                label: 'Equipment',
                value: '${event.assignedEquipmentIds.length} item(s)',
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w500)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final FlightStatus status;
  const _StatusBadge({required this.status});

  Color get _color {
    switch (status) {
      case FlightStatus.weatherCheck:              return Colors.teal;
      case FlightStatus.weatherUnsafe:             return Colors.deepOrange;
      case FlightStatus.readyForAssignment:        return Colors.indigo;
      case FlightStatus.readyForFlight:            return Colors.green.shade700;
      case FlightStatus.reschedulePendingCustomer: return Colors.amber;
      case FlightStatus.approved:                  return Colors.green;
      case FlightStatus.cancelled:                 return Colors.red;
      case FlightStatus.completed:                 return Colors.blue;
      default:                                     return Colors.grey;
    }
  }

  String get _label {
    switch (status) {
      case FlightStatus.weatherCheck:              return 'Weather Check';
      case FlightStatus.weatherUnsafe:             return 'Weather Unsafe';
      case FlightStatus.readyForAssignment:        return 'Ready for Assignment';
      case FlightStatus.readyForFlight:            return 'Ready for Flight';
      case FlightStatus.reschedulePendingCustomer: return 'Pending Customer';
      case FlightStatus.approved:                  return 'Approved';
      case FlightStatus.cancelled:                 return 'Cancelled';
      case FlightStatus.completed:                 return 'Completed';
      default:                                     return status.name;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color:        _color.withOpacity(0.15),
        border:       Border.all(color: _color.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label,
        style: TextStyle(color: _color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}

// ── Weather Check Card ────────────────────────────────────────────────────────

class _WeatherCheckCard extends StatelessWidget {
  final WeatherData? autoWeatherData;
  final bool isChecking;
  final VoidCallback onRefresh;
  final TextEditingController windSpeedController;
  final TextEditingController visibilityController;
  final TextEditingController conditionController;
  final TextEditingController humidityController;
  final VoidCallback onSubmit;

  const _WeatherCheckCard({
    required this.autoWeatherData,
    required this.isChecking,
    required this.onRefresh,
    required this.windSpeedController,
    required this.visibilityController,
    required this.conditionController,
    required this.humidityController,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.cloud, color: Colors.teal.shade700),
                const SizedBox(width: 8),
                const Text(
                  'Weather Check',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Weather is fetched automatically. You can also override it manually below.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const Divider(height: 24),

            // ── Auto section ─────────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.auto_mode, color: Colors.teal.shade600, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Automatic (Live Data)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.teal.shade700,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: isChecking ? null : onRefresh,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh'),
                  style: TextButton.styleFrom(foregroundColor: Colors.teal),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (isChecking) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Fetching live weather data…',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ] else if (autoWeatherData != null) ...[
              _AutoWeatherRow(label: 'Location',   value: autoWeatherData!.location),
              _AutoWeatherRow(label: 'Condition',  value: autoWeatherData!.condition),
              _AutoWeatherRow(label: 'Wind Speed', value: '${autoWeatherData!.windSpeed.toStringAsFixed(1)} km/h'),
              _AutoWeatherRow(label: 'Visibility', value: '${autoWeatherData!.visibility} m'),
              _AutoWeatherRow(label: 'Humidity',   value: '${autoWeatherData!.humidity}%'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: autoWeatherData!.isSafeToFly
                      ? Colors.green.shade50
                      : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: autoWeatherData!.isSafeToFly
                        ? Colors.green.shade300
                        : Colors.red.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      autoWeatherData!.isSafeToFly
                          ? Icons.check_circle
                          : Icons.cancel,
                      color: autoWeatherData!.isSafeToFly ? Colors.green : Colors.red,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      autoWeatherData!.isSafeToFly
                          ? 'Auto evaluation: SAFE to fly'
                          : 'Auto evaluation: NOT SAFE to fly',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: autoWeatherData!.isSafeToFly ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Text(
                'No live data yet. Tap Refresh to fetch.',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              ),
            ],

            const Divider(height: 28),

            // ── Manual override section ───────────────────────────────────
            Row(
              children: [
                Icon(Icons.edit_note, color: Colors.indigo.shade600, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Manual Override',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.indigo.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Fields are pre-filled from auto data. Edit any value to override.',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: windSpeedController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Wind Speed (km/h)',
                      border: OutlineInputBorder(),
                      hintText: 'e.g. 18',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: visibilityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Visibility (m)',
                      border: OutlineInputBorder(),
                      hintText: 'e.g. 8000',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: conditionController,
                    decoration: const InputDecoration(
                      labelText: 'Condition',
                      border: OutlineInputBorder(),
                      hintText: 'e.g. Clear',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: humidityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Humidity (%)',
                      border: OutlineInputBorder(),
                      hintText: 'e.g. 65',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSubmit,
                icon:  const Icon(Icons.check_circle_outline),
                label: const Text('Evaluate Weather Safety'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AutoWeatherRow extends StatelessWidget {
  final String label;
  final String value;
  const _AutoWeatherRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w500)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// ── Weather Unsafe Card ───────────────────────────────────────────────────────

class _WeatherUnsafeCard extends StatelessWidget {
  final bool hasCancellationRequest;
  final VoidCallback onReschedule;
  final VoidCallback onCancel;

  const _WeatherUnsafeCard({
    required this.hasCancellationRequest,
    required this.onReschedule,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.deepOrange.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.deepOrange.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.deepOrange.shade700),
                const SizedBox(width: 8),
                Text(
                  'Weather Unsafe',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepOrange.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Conditions are not safe for flying. Choose how to proceed.',
              style: TextStyle(color: Colors.deepOrange.shade800, fontSize: 13),
            ),
            const SizedBox(height: 16),
            if (hasCancellationRequest) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.hourglass_top_rounded,
                        color: Colors.orange.shade800, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cancellation request is pending in Booking Change Requests.',
                        style: TextStyle(
                          color: Colors.orange.shade900,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasCancellationRequest ? null : onReschedule,
                    icon: const Icon(Icons.calendar_today),
                    label: const Text('Reschedule'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.indigo,
                      side: const BorderSide(color: Colors.indigo),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasCancellationRequest ? null : onCancel,
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(
                      hasCancellationRequest ? 'Pending' : 'Cancel Event',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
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

// ── Assignment Card ───────────────────────────────────────────────────────────

class _AssignmentCard extends StatelessWidget {
  final FlightEventModel event;
  final List<PilotModel> availablePilots;
  final List<EquipmentGroupModel> availableEquipment;
  final ValueChanged<String?> onAssignPilot;
  final ValueChanged<String?> onAssignEquipment;

  // ── Design tokens ──────────────────────────────────────────
  static const _accent   = Color(0xFF3D5AFE);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF9E9E9E);
  static const _textMid  = Color(0xFF757575);
  static const _border   = Color(0xFFE8EAF6);
  static const _green    = Color(0xFF2E7D32);
  static const _greenBg  = Color(0xFFE8F5E9);

  const _AssignmentCard({
    required this.event,
    required this.availablePilots,
    required this.availableEquipment,
    required this.onAssignPilot,
    required this.onAssignEquipment,
  });

  @override
  Widget build(BuildContext context) {
    final allAssigned = event.hasPilot && event.hasEquipment;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: allAssigned ? _green.withOpacity(0.3) : _border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.assignment_ind_rounded,
                      color: _accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assign Pilot & Equipment',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Weather cleared. Assign resources for this flight.',
                        style: TextStyle(fontSize: 12, color: _textGrey),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),
            _sectionDivider(),
            const SizedBox(height: 16),

            // ── Pilot dropdown ────────────────────────────────
            _sectionLabel('PILOT'),
            const SizedBox(height: 8),
            _buildDropdown<String>(
              value: event.assignedPilotId,
              hint: 'Select a pilot',
              prefixIcon: Icons.flight_takeoff_rounded,
              isAssigned: event.hasPilot,
              items: availablePilots
                  .map((p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name,
                            style: const TextStyle(
                                fontSize: 14, color: _textDark)),
                      ))
                  .toList(),
              onChanged: onAssignPilot,
            ),

            const SizedBox(height: 16),

            // ── Equipment dropdown ────────────────────────────
            _sectionLabel('EQUIPMENT GROUP'),
            const SizedBox(height: 8),
            _buildDropdown<String>(
              value: event.assignedEquipmentIds.isNotEmpty
                  ? event.assignedEquipmentIds.first
                  : null,
              hint: 'Select equipment group',
              prefixIcon: Icons.workspaces_rounded,
              isAssigned: event.assignedEquipmentIds.isNotEmpty,
              items: availableEquipment
                  .map((e) => DropdownMenuItem(
                        value: e.id,
                        child: Text(e.groupName,
                            style: const TextStyle(
                                fontSize: 14, color: _textDark)),
                      ))
                  .toList(),
              onChanged: onAssignEquipment,
            ),

            // ── Equipment count chip ──────────────────────────
            if (event.assignedEquipmentIds.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      color: _green, size: 15),
                  const SizedBox(width: 6),
                  Text(
                    '${event.assignedEquipmentIds.length} equipment item'
                    '${event.assignedEquipmentIds.length == 1 ? '' : 's'} assigned',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _green,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],

            // ── All assigned banner ───────────────────────────
            if (allAssigned) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _greenBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _green.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.check_circle_outline_rounded,
                          color: _green, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'All assignments complete. Ready for flight.',
                        style: TextStyle(
                          color: _green,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: _textMid,
      ),
    );
  }

  Widget _sectionDivider() =>
      Container(height: 1, color: _border);

  Widget _buildDropdown<T>({
    required T? value,
    required String hint,
    required IconData prefixIcon,
    required bool isAssigned,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAssigned ? _green.withOpacity(0.4) : _border,
          width: 1.5,
        ),
      ),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: Color(0xFFBDBDBD), fontSize: 14),
          prefixIcon: Icon(prefixIcon,
              color: isAssigned ? _green : _textGrey, size: 18),
          suffixIcon: isAssigned
              ? const Icon(Icons.check_circle_rounded,
                  color: _green, size: 18)
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        ),
        dropdownColor: Colors.white,
        borderRadius: BorderRadius.circular(12),
        style: const TextStyle(fontSize: 14, color: _textDark),
        icon: const Icon(Icons.keyboard_arrow_down_rounded,
            color: _textGrey, size: 20),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
} 

// ── Ready for Flight Card ─────────────────────────────────────────────────────

class _ReadyForFlightCard extends StatelessWidget {
  final FlightEventModel event;
  final VoidCallback onConfirm;

  const _ReadyForFlightCard({required this.event, required this.onConfirm});

  Future<String> _fetchPilotName(String pilotId) async {
    final doc = await FirebaseFirestore.instance
        .collection('pilots')
        .doc(pilotId)
        .get();
    return doc.data()?['name'] ?? pilotId;
  }

  Future<List<String>> _fetchEquipmentNames(List<String> equipmentIds) async {
  if (equipmentIds.isEmpty) return [];
  
  final futures = equipmentIds.map((id) => FirebaseFirestore.instance
      .collection('equipment_groups') // fixed collection name
      .doc(id)
      .get());
  
  final List<DocumentSnapshot> docs = await Future.wait(futures);
  return docs.map((doc) => (doc.data() as Map<String, dynamic>?)?['groupName'] as String? ?? doc.id).toList();
}

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.green.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.green.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flight_takeoff, color: Colors.green.shade700),
                const SizedBox(width: 8),
                Text(
                  'Ready for Flight',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Pilot and equipment have been assigned. Confirm to approve the flight.',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const SizedBox(height: 12),

            // Pilot name lookup
            if (event.assignedPilotId != null)
              FutureBuilder<String>(
                future: _fetchPilotName(event.assignedPilotId!),
                builder: (context, snapshot) {
                  final pilotName = snapshot.data ?? event.assignedPilotId!;
                  return _InfoRow(
                    icon: Icons.person,
                    label: 'Pilot',
                    value: snapshot.connectionState == ConnectionState.waiting
                        ? 'Loading...'
                        : pilotName,
                  );
                },
              )
            else
              const _InfoRow(
                icon: Icons.person,
                label: 'Pilot',
                value: '—',
              ),

            // Equipment group names lookup
            FutureBuilder<List<String>>(
  future: _fetchEquipmentNames(event.assignedEquipmentIds),
  builder: (context, snapshot) {
    final String equipmentDisplay;
    if (snapshot.connectionState == ConnectionState.waiting) {
      equipmentDisplay = 'Loading...';
    } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
      equipmentDisplay = snapshot.data!.join(', ');
    } else {
      equipmentDisplay = '${event.assignedEquipmentIds.length} item(s) assigned';
    }
    return _InfoRow(
      icon: Icons.build,
      label: 'Equipment', // label shown in UI
      value: equipmentDisplay, // now shows groupName values e.g. "Drone A, Drone B"
    );
  },
),

            const SizedBox(height: 16),
            SizedBox(width: double.infinity),
          ],
        ),
      ),
    );
  }
} 

// ── Reschedule Pending Card ───────────────────────────────────────────────────

// ── Reschedule Pending Card ───────────────────────────────────────────────────

class _ReschedulePendingCard extends StatelessWidget {
  final FlightEventModel event;

  // ── Design tokens ──────────────────────────────────────────
  static const _orange   = Color(0xFFE65100);
  static const _orangeBg = Color(0xFFFFF3E0);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF9E9E9E);
  static const _textMid  = Color(0xFF757575);
  static const _border   = Color(0xFFE8EAF6);

  const _ReschedulePendingCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _orange.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _orangeBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.hourglass_top_rounded,
                      color: _orange, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Awaiting Customer Response',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Reschedule request sent',
                        style: TextStyle(fontSize: 12, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _orangeBg,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: _orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _orange,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'PENDING',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: _orange,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Container(height: 1, color: _border),
            const SizedBox(height: 14),

            // ── Body text ─────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _orangeBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: _orange, size: 15),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'A reschedule request has been sent to the customer. '
                      'Waiting for them to choose a new available slot.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _orange,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Info rows ─────────────────────────────────────
            if (event.scheduledDate != null) ...[
              const SizedBox(height: 14),
              _buildInfoRow(
                icon: Icons.calendar_today_rounded,
                label: 'CURRENT DATE',
                value: DateFormat('MMM dd, yyyy').format(event.scheduledDate),
              ),
            ],
            if (event.rescheduleReason != null &&
                event.rescheduleReason!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildInfoRow(
                icon: Icons.notes_rounded,
                label: 'REASON',
                value: event.rescheduleReason!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5F5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: _textMid),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: _textGrey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
} 
