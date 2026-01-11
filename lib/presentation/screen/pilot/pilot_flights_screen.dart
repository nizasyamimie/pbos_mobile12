import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/flight_event_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/pilot_service.dart';
import '../../../home/models/flight_event_model.dart';

class PilotFlightsScreen extends StatefulWidget {
  const PilotFlightsScreen({Key? key}) : super(key: key);

  @override
  State<PilotFlightsScreen> createState() => _PilotFlightsScreenState();
}

class _PilotFlightsScreenState extends State<PilotFlightsScreen> {
  final flightEventService = FlightEventService();
  final authService = AuthService();
  final pilotService = PilotService();
  String? _pilotId;

  @override
  void initState() {
    super.initState();
    _loadPilotId();
  }

  Future<void> _loadPilotId() async {
    final currentUserId = authService.currentUser?.uid;
    if (currentUserId != null) {
      final pilot = await pilotService.getPilotByUid(currentUserId);
      if (mounted) {
        setState(() {
          _pilotId = pilot?.id;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = authService.currentUser?.uid;

    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: Text('Not logged in')),
      );
    }

    if (_pilotId == null) {
      return const Scaffold(
        appBar: null,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Assigned Flights'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: StreamBuilder<List<FlightEventModel>>(
        stream: flightEventService.getFlightEventsByPilot(_pilotId!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final flights = snapshot.data ?? [];

          if (flights.isEmpty) {
            return const Center(child: Text('No assigned flights'));
          }

          return ListView.builder(
            itemCount: flights.length,
            itemBuilder: (context, index) {
              final flight = flights[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('MMM dd, yyyy').format(flight.scheduledDate),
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
                              color: _getStatusColor(flight.status).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              flight.status.name.toUpperCase(),
                              style: TextStyle(
                                color: _getStatusColor(flight.status),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Time: ${flight.timeRange}'),
                      Text('Customers: ${flight.customerIds.length}'),
                      if (flight.notes != null && flight.notes!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Notes: ${flight.notes}',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _getStatusColor(FlightStatus status) {
    switch (status) {
      case FlightStatus.pending:
        return Colors.orange;
      case FlightStatus.approved:
        return Colors.green;
      case FlightStatus.rescheduled:
        return Colors.blue;
      case FlightStatus.cancelled:
        return Colors.red;
      case FlightStatus.completed:
        return Colors.grey;
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await authService.logout();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/');
    }
  }
}
