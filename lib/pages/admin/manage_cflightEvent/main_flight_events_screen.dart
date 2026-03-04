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
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Manage States')),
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
          return const Center(child: Text('No flight events found in manage states'));
        }

        return ListView.builder(
          itemCount: filteredEvents.length,
          itemBuilder: (context, index) {
            final event = filteredEvents[index];
            return _FlightEventCard(
              event: event,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FlightEventDetailScreen(eventId: event.id),
                  ),
                );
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
      case FlightStatus.reschedulePendingCustomer:
        return 'Reschedule Pending Customer';
      default:
        return status.name;
    }
  }
}

class _FlightEventCard extends StatelessWidget {
  final FlightEventModel event;
  final VoidCallback onTap;

  const _FlightEventCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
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
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(event.status).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      event.status.name.toUpperCase(),
                      style: TextStyle(
                        color: _getStatusColor(event.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Time: ${event.timeRange}'),
              Text('Customers: ${event.customerIds.length}'),
              if (event.assignedPilotId != null) const Text('Pilot Assigned: Yes'),
              if (event.assignedEquipmentIds.isNotEmpty)
                Text('Equipment Assigned: ${event.assignedEquipmentIds.length}'),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(FlightStatus status) {
    switch (status) {
      case FlightStatus.weatherCheck:
        return Colors.teal;
      case FlightStatus.weatherUnsafe:
        return Colors.deepOrange;
      case FlightStatus.readyForAssignment:
        return Colors.indigo;
      case FlightStatus.reschedulePendingCustomer:
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }
}