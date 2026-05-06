import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/flight_event_service.dart';
import '../../../model/flight_event_model.dart';
import 'flight_event_detail_screen.dart';

class ManageFlightEventsScreen extends StatefulWidget {
  const ManageFlightEventsScreen({Key? key}) : super(key: key);

  @override
  State<ManageFlightEventsScreen> createState() => _ManageFlightEventsScreenState();
}

class _ManageFlightEventsScreenState extends State<ManageFlightEventsScreen> {
  final FlightEventService _flightEventService = FlightEventService();
  FlightStatus? _filterStatus;

  static const List<FlightStatus> _manageStatuses = [
    FlightStatus.weatherCheck,
    FlightStatus.weatherUnsafe,
    FlightStatus.readyForAssignment,
    FlightStatus.readyForFlight,                // ← added
    FlightStatus.reschedulePendingCustomer,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Flight Events'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<FlightStatus?>(
              value: _filterStatus,
              decoration: const InputDecoration(
                labelText: 'Filter by Status',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.filter_list),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Active States')),
                ..._manageStatuses.map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(_getStatusLabel(status)),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _filterStatus = value),
            ),
          ),
          Expanded(child: _buildFlightEventsView()),
        ],
      ),
    );
  }

  Widget _buildFlightEventsView() {
    return StreamBuilder<List<FlightEventModel>>(
      stream: _flightEventService.getAllFlightEvents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final events = (snapshot.data ?? [])
            .where((e) => _manageStatuses.contains(e.status))
            .toList();

        final filteredEvents = _filterStatus == null
            ? events
            : events.where((e) => e.status == _filterStatus).toList();

        if (filteredEvents.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.inbox, size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                Text(
                  'No flight events found',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: filteredEvents.length,
          itemBuilder: (context, index) {
            final event = filteredEvents[index];
            return _FlightEventCard(
              event: event,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FlightEventDetailScreen(eventId: event.id),
                  ),
                );
                // Refresh is handled by StreamBuilder — no manual reload needed
              },
            );
          },
        );
      },
    );
  }

  String _getStatusLabel(FlightStatus status) {
    switch (status) {
      case FlightStatus.weatherCheck:
        return 'Weather Check';
      case FlightStatus.weatherUnsafe:
        return 'Weather Unsafe';
      case FlightStatus.readyForAssignment:
        return 'Ready for Assignment';
      case FlightStatus.readyForFlight:
        return 'Ready for Flight';
      case FlightStatus.reschedulePendingCustomer:
        return 'Pending Customer Response';
      default:
        return status.name;
    }
  }
}

class _FlightEventCard extends StatelessWidget {
  final FlightEventModel event;
  final VoidCallback onTap;

  const _FlightEventCard({required this.event, required this.onTap});

  Color _getStatusColor(FlightStatus status) {
    switch (status) {
      case FlightStatus.weatherCheck:
        return Colors.teal;
      case FlightStatus.weatherUnsafe:
        return Colors.deepOrange;
      case FlightStatus.readyForAssignment:
        return Colors.indigo;
      case FlightStatus.readyForFlight:
        return Colors.green.shade700;
      case FlightStatus.reschedulePendingCustomer:
        return Colors.amber.shade700;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(FlightStatus status) {
    switch (status) {
      case FlightStatus.weatherCheck:
        return 'Weather Check';
      case FlightStatus.weatherUnsafe:
        return 'Weather Unsafe';
      case FlightStatus.readyForAssignment:
        return 'Ready for Assignment';
      case FlightStatus.readyForFlight:
        return 'Ready for Flight';
      case FlightStatus.reschedulePendingCustomer:
        return 'Pending Customer';
      default:
        return status.name;
    }
  }

  IconData _getStatusIcon(FlightStatus status) {
    switch (status) {
      case FlightStatus.weatherCheck:
        return Icons.cloud;
      case FlightStatus.weatherUnsafe:
        return Icons.warning_amber_rounded;
      case FlightStatus.readyForAssignment:
        return Icons.assignment_ind;
      case FlightStatus.readyForFlight:
        return Icons.flight_takeoff;
      case FlightStatus.reschedulePendingCustomer:
        return Icons.hourglass_top;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor(event.status);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withOpacity(0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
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
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_getStatusIcon(event.status), size: 13, color: color),
                        const SizedBox(width: 4),
                        Text(
                          _getStatusLabel(event.status),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.access_time, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(event.timeRange, style: TextStyle(color: Colors.grey.shade700)),
                  const SizedBox(width: 16),
                  Icon(Icons.people, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(
                    '${event.customerIds.length} customer(s)',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
              if (event.hasPilot || event.hasEquipment) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (event.hasPilot) ...[
                      const Icon(Icons.check_circle, size: 14, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(
                        'Pilot assigned',
                        style: TextStyle(color: Colors.green.shade700, fontSize: 13),
                      ),
                      const SizedBox(width: 12),
                    ],
                    if (event.hasEquipment) ...[
                      const Icon(Icons.check_circle, size: 14, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(
                        '${event.assignedEquipmentIds.length} equipment',
                        style: TextStyle(color: Colors.green.shade700, fontSize: 13),
                      ),
                    ],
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