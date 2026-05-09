import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../model/booking_action_model.dart';
import '../../model/flight_event_model.dart';
import '../../services/flight_event_service.dart';
import 'paragliding_schedule.dart';
import '../../services/booking_action_service.dart';

class FlightsScreen extends StatefulWidget {
  const FlightsScreen({super.key});

  @override
  FlightsScreenState createState() => FlightsScreenState();
}
class FlightsScreenState extends State<FlightsScreen>
    with SingleTickerProviderStateMixin {
  final FlightEventService _flightEventService =FlightEventService();
  final BookingActionService _bookingActionService = BookingActionService();  
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 2, vsync: this);
  }
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // OPEN RESCHEDULE CALENDAR (ONLY AFTER APPROVAL)
  // ─────────────────────────────────────────────
  Future<void> _openRescheduleCalendar(
    FlightEventModel flight,
  ) async {
    try {
      final action = await _bookingActionService.getCurrentRescheduleAction(flight.id);
      if (action == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No reschedule request found. Please request a reschedule first.'),
          ),
        );
        return;
      }

      if (action.status == BookingActionStatus.pendingAdminReview) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your reschedule request is pending admin approval.'),
          ),
        );
        return;
      }

      if (action.status == BookingActionStatus.rejected) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your reschedule request was rejected. Please contact support.'),
          ),
        );
        return;
      }

      if (action.status != BookingActionStatus.approved) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reschedule request cannot proceed at this time.'),
          ),
        );
        return;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ParaglidingScheduleScreen(
            isReschedule: true,
            bookingId: flight.bookingId,
            flightEventId: flight.id,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open reschedule calendar: $e')),
      );
    }
  }

  Future<void> _requestReschedule(FlightEventModel flight) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Reschedule'),
        content: const Text('Send a reschedule request to the admin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send Request'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      await _bookingActionService.createRescheduleAction(
        flightEventId: flight.id,
        bookingId: flight.bookingId,
        customerId: currentUser.uid,
        requestedNewDate: Timestamp.fromDate(flight.scheduledDate),
        requestedTimeSlot: flight.timeRange,
        rescheduleReason: 'Customer requested reschedule',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reschedule request sent to admin.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to request reschedule: $e')),
      );
    }
  }

  // ─────────────────────────────────────────────
  // REJECT RESCHEDULE
  // ─────────────────────────────────────────────

  Future<void> _handleRejectReschedule(
      FlightEventModel event) async {
    final confirmed =
    await _showRejectConfirmDialog(event);
    if (confirmed != true) return;
    try {
      await _flightEventService
          .respondToReschedule(
        eventId: event.id,
        accept: false,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: const Text(
              '❌ Reschedule rejected. Refund will be processed.'),
          backgroundColor: Colors.red[700],
        ),
      );

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content:
          Text('Something went wrong: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<bool?> _showRejectConfirmDialog(
      FlightEventModel event) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.info_outline,
                color: Colors.orange),
            SizedBox(width: 8),
            Text('Cancel & Refund'),
          ],
        ),
        content: const Text(
          'By rejecting this reschedule, '
              'your booking will be cancelled '
              'and a refund will be issued.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Go Back'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, true),
            style:
            ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child:
            const Text('Confirm Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancelFlight(FlightEventModel flight) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red),
          SizedBox(width: 8),
          Text('Cancel Flight'),
        ],
      ),
      content: const Text(
        'Are you sure you want to cancel this flight? A refund will be processed.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Go Back'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          child: const Text('Confirm Cancel'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;
  try {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) throw Exception('User not authenticated');

    await _bookingActionService.createCancellationAction(
      flightEventId: flight.id,
      bookingId: flight.bookingId,
      customerId: currentUser.uid,
      cancellationReason: 'Customer requested cancellation',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Flight cancelled. Refund will be processed.'),
        backgroundColor: Colors.red[700],
      ),
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Something went wrong: $e')),
    );
  }
}

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body:
      StreamBuilder<List<FlightEventModel>>(
        stream:
        _flightEventService
            .getCustomerFlights(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
                child:
                CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _buildErrorState(
                'Failed to load flights: '
                    '${snapshot.error}');
          }
          final all = snapshot.data ?? [];
          final rescheduleFlights = all
              .where((f) =>
          f.status ==
              FlightStatus
                  .reschedulePendingCustomer)
              .toList();
          final upcomingFlights = all
              .where((f) =>
          f.status ==
              FlightStatus.approved ||
              f.status ==
                  FlightStatus.readyForFlight)
              .toList();
          final completedFlights = all
              .where((f) =>
          f.status ==
              FlightStatus.completed)
              .toList();
          return _buildFlightsContent(
            rescheduleFlights:
            rescheduleFlights,
            upcomingFlights:
            upcomingFlights,
            completedFlights:
            completedFlights,
          );
        },
      ),
      floatingActionButton:
      FloatingActionButton(
        onPressed: () =>
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                const ParaglidingScheduleScreen(),
              ),
            ),
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFlightsContent({
    required List<FlightEventModel>
    rescheduleFlights,
    required List<FlightEventModel>
    upcomingFlights,
    required List<FlightEventModel>
    completedFlights,

  }) {
    return Column(
      children: [
        Container(
          color: Colors.green[800],
          padding:
          const EdgeInsets.fromLTRB(
              16,
              50,
              16,
              0),
          width: double.infinity,
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Flights',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight:
                  FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              TabBar(
                controller:
                _tabController,
                tabs: const [
                  Tab(text: 'Upcoming'),
                  Tab(text: 'Completed'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child:
          TabBarView(
            controller:
            _tabController,
            children: [
              _buildUpcomingTab(
                rescheduleFlights:
                rescheduleFlights,
                upcomingFlights:
                upcomingFlights,
              ),
              _buildCompletedTab(
                  completedFlights),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // UPCOMING TAB
  // ─────────────────────────────────────────────

  Widget _buildUpcomingTab({
    required List<FlightEventModel>
    rescheduleFlights,
    required List<FlightEventModel>
    upcomingFlights,
  }) {
    return ListView(
      padding:
      const EdgeInsets.all(16),
      children: [
        if (rescheduleFlights.isNotEmpty)
          ...rescheduleFlights.map(
                (flight) => Padding(
              padding:
              const EdgeInsets.only(
                  bottom: 16),
              child:
              _buildRescheduleCard(
                  flight),
            ),
          ),
        ...upcomingFlights.map(
              (flight) => Padding(
            padding:
            const EdgeInsets.only(
                bottom: 12),
            child:
            _buildUpcomingFlightCard(
                flight),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // RESCHEDULE CARD
  // ─────────────────────────────────────────────

  Widget _buildRescheduleCard(
      FlightEventModel flight) {
    final fmt =
    DateFormat(
        'EEE, dd MMM yyyy');
    final bookingDate = flight.scheduledDate;
    return Container(
      padding:
      const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
        BorderRadius.circular(14),
        border: Border.all(
            color: Colors.orange),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            'Reschedule Request',
            style: TextStyle(
              fontWeight:
              FontWeight.bold,
              color: Colors.orange[700],
            ),
          ),
          const SizedBox(height: 10),
          Text('Slot date: ''${fmt.format(bookingDate)}'),
          Text('slot time: ${flight.timeRange}'),
          if (flight.rescheduleReason != null && flight.rescheduleReason!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Reason: ${flight.rescheduleReason}',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Select a new available slot to confirm your reschedule.',
            style: TextStyle(color: Colors.grey[700]),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child:
                OutlinedButton(
                  onPressed: () =>
                      _handleRejectReschedule(
                          flight),
                  child:
                  const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child:
                ElevatedButton(
                  onPressed: () => _openRescheduleCalendar(flight),
                  child: const Text('Choose New Time'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // UPCOMING CARD
  // ─────────────────────────────────────────────

  Widget _buildUpcomingFlightCard(FlightEventModel flight) {
  final fmt = DateFormat('EEE, dd MMM yyyy');
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          fmt.format(flight.scheduledDate),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Slot Time: ${flight.timeRange}',
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        if (flight.assignedPilotId != null)
          FutureBuilder<String>(
            future: _flightEventService.getPilotName(flight.assignedPilotId!),
            builder: (context, snapshot) {
              final pilotName = snapshot.data ?? 'Loading...';
              return Text(
                'Pilot: $pilotName',
                style: const TextStyle(color: Colors.grey),
              );
            },
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _requestReschedule(flight),
                child: const Text('Reschedule'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _handleCancelFlight(flight),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────
// COMPLETED TAB
// ─────────────────────────────────────────────
  Widget _buildCompletedTab(
      List<FlightEventModel>
      completedFlights) {
    return ListView.builder(
      padding:
      const EdgeInsets.all(16),
      itemCount:
      completedFlights.length,
      itemBuilder:
          (context, index) {
        final flight =
        completedFlights[index];
        return Text(
            flight.timeRange);
      },
    );
  }
  Widget _buildErrorState(
      String message) {
    return Center(
      child: Text(message),
    );
  }
}