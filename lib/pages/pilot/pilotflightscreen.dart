import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/flight_event_service.dart';
import '../../services/auth_service.dart';
import '../../services/pilot_service.dart';
import '../../services/customer_service.dart';
import '../../model/flight_event_model.dart';
import 'pilot_equipment_update_screen.dart';
import 'pilot_equipment_tab.dart';

class PilotFlights extends StatefulWidget {
  const PilotFlights({Key? key}) : super(key: key);

  @override
  State<PilotFlights> createState() => _PilotFlightsState();
}

class _PilotFlightsState extends State<PilotFlights>
    with SingleTickerProviderStateMixin {
  final flightEventService = FlightEventService();
  final authService = AuthService();
  final pilotService = PilotService();
  final customerService = CustomerService();
  late final TabController _tabController;
  String? _pilotId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadPilotId();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // LOAD PILOT ID
  // ─────────────────────────────────────────────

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

  // ─────────────────────────────────────────────
  // LOGOUT
  // ─────────────────────────────────────────────

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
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

  // ─────────────────────────────────────────────
  // STATUS COLOR
  // ─────────────────────────────────────────────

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
      case FlightStatus.waitingEquipmentCheck:
        return Colors.purple;
      default:
        return Colors.black;
    }
  }

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────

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
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: StreamBuilder<List<FlightEventModel>>(
        stream: flightEventService.getFlightEventsByPilot(_pilotId!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _buildErrorState(
                'Failed to load flights: ${snapshot.error}');
          }

          final all = snapshot.data ?? [];

          // Show only approved flights as upcoming
          final upcomingFlights = all
              .where((f) => f.status == FlightStatus.approved)
              .toList();

          // Show only completed flights
          final completedFlights = all
              .where((f) => f.status == FlightStatus.completed)
              .toList();

          return _buildFlightsContent(
            upcomingFlights: upcomingFlights,
            completedFlights: completedFlights,
          );
        },
      ),
    );
  }

  Widget _buildFlightsContent({
    required List<FlightEventModel> upcomingFlights,
    required List<FlightEventModel> completedFlights,
  }) {
    return Column(
      children: [
        // ── Green Header (same as customer) ──
        Container(
          color: Colors.green[800],
          padding: const EdgeInsets.fromLTRB(16, 50, 16, 0),
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Flights',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    onPressed: _handleLogout,
                    tooltip: 'Logout',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Upcoming'),
                  Tab(text: 'Completed'),
                  Tab(text: 'Equipment'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUpcomingTab(upcomingFlights),
              _buildCompletedTab(completedFlights),
              const PilotEquipmentTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // UPCOMING TAB
  // ─────────────────────────────────────────────

  Widget _buildUpcomingTab(List<FlightEventModel> flights) {
    if (flights.isEmpty) {
      return const Center(child: Text('No upcoming flights'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: flights
          .map((flight) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildFlightCard(flight),
              ))
          .toList(),
    );
  }

  // ─────────────────────────────────────────────
  // COMPLETED TAB
  // ─────────────────────────────────────────────

  Widget _buildCompletedTab(List<FlightEventModel> flights) {
    if (flights.isEmpty) {
      return const Center(child: Text('No completed flights'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: flights
          .map((flight) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildFlightCard(flight),
              ))
          .toList(),
    );
  }

  // ─────────────────────────────────────────────
  // FLIGHT CARD
  // ─────────────────────────────────────────────

  Widget _buildFlightCard(FlightEventModel flight) {
    final fmt = DateFormat('EEE, dd MMM yyyy');
    final statusColor = _getStatusColor(flight.status);
    final isApproved = flight.status == FlightStatus.approved;
    final isCompleted = flight.status == FlightStatus.completed;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date + Status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                fmt.format(flight.scheduledDate),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isCompleted
                      ? 'COMPLETED'
                      : flight.status.name.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Time range
          Row(
            children: [
              const Icon(Icons.access_time,
                  size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                flight.timeRange,
                style: TextStyle(color: Colors.grey[700]),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Customer count
          Row(
            children: [
              const Icon(Icons.people,
                  size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              FutureBuilder<String>(
                future: _getFirstCustomerName(flight.customerIds),
                builder: (context, snapshot) {
                  final name = snapshot.data ?? 'Customer';
                  return Text(
                    name,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
            ],
          ),
          // Notes
          if (flight.notes != null && flight.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.notes, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    flight.notes!,
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          // Action Buttons
          if (isApproved) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _startFlight(flight),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Start Flight',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _markFlightDone(flight),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (isCompleted) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Flight Completed',
                  style: TextStyle(
                    color: Colors.grey[800],
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // ACTION METHODS
  // ─────────────────────────────────────────────

  Future<void> _startFlight(FlightEventModel flight) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Flight started'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _markFlightDone(FlightEventModel flight) async {
    try {
      // Update flight status to "waitingEquipmentCheck"
      await FirebaseFirestore.instance
          .collection('flight_events')
          .doc(flight.id)
          .update({
        'status': FlightStatus.waitingEquipmentCheck.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        // Navigate to Equipment Update Screen
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PilotEquipmentUpdateScreen(
              flightId: flight.id,
              assignedEquipmentIds: flight.assignedEquipmentIds,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<String> _getFirstCustomerName(List<String> customerIds) async {
    if (customerIds.isEmpty) return 'No customers';
    try {
      final customer = await customerService.getCustomerById(customerIds[0]);
      return customer?.name ?? 'Customer';
    } catch (e) {
      return 'Customer';
    }
  }

  Widget _buildErrorState(String message) {
    return Center(child: Text(message));
  }
}