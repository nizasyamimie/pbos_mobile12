import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../model/flight_event_model.dart';
import '../../services/flight_event_service.dart';
import 'paragliding_schedule.dart';

class FlightsScreen extends StatefulWidget {
  const FlightsScreen({Key? key}) : super(key: key);

  @override
  _FlightsScreenState createState() => _FlightsScreenState();
}

class _FlightsScreenState extends State<FlightsScreen>
    with SingleTickerProviderStateMixin {
  final FlightEventService _flightEventService = FlightEventService();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // RESCHEDULE RESPONSE
  // ─────────────────────────────────────────────

  Future<void> _handleRescheduleDecision(
      FlightEventModel event, bool accept) async {
    if (!accept) {
      // Show confirmation + refund info before rejecting
      final confirmed = await _showRejectConfirmDialog(event);
      if (confirmed != true) return;
    }

    try {
      await _flightEventService.respondToReschedule(
        eventId: event.id,
        accept: accept,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accept
              ? '✅ Reschedule accepted! Your flight is confirmed.'
              : '❌ Reschedule rejected. Refund will be processed.'),
          backgroundColor: accept ? Colors.green[700] : Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<bool?> _showRejectConfirmDialog(FlightEventModel event) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            SizedBox(width: 8),
            Text('Cancel & Refund'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'By rejecting this reschedule, your booking will be cancelled and a refund will be issued.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Refund Info',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '• Full refund will be processed.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const Text(
                    '• Refund timeline: 3–7 business days.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Our team will contact you to arrange the refund.',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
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
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<FlightEventModel>>(
        stream: _flightEventService.getCustomerFlights(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _buildErrorState('Failed to load flights: ${snapshot.error}');
          }

          final all = snapshot.data ?? [];

          final rescheduleFlights = all
              .where((f) =>
                  f.status == FlightStatus.reschedulePendingCustomer)
              .toList();

          final upcomingFlights = all
              .where((f) => f.status == FlightStatus.approved)
              .toList();

          final completedFlights = all
              .where((f) => f.status == FlightStatus.completed)
              .toList();

          return _buildFlightsContent(
            rescheduleFlights: rescheduleFlights,
            upcomingFlights: upcomingFlights,
            completedFlights: completedFlights,
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const ParaglidingScheduleScreen()),
        ),
        backgroundColor: Colors.green,
        tooltip: 'Book New Flight',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFlightsContent({
    required List<FlightEventModel> rescheduleFlights,
    required List<FlightEventModel> upcomingFlights,
    required List<FlightEventModel> completedFlights,
  }) {
    return Column(
      children: [
        Container(
          color: Colors.green[800],
          padding: const EdgeInsets.fromLTRB(16, 50, 16, 0),
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Flights',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage your paragliding adventures',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: [
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Upcoming'),
                        if (rescheduleFlights.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${rescheduleFlights.length}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Tab(text: 'Completed'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUpcomingTab(
                rescheduleFlights: rescheduleFlights,
                upcomingFlights: upcomingFlights,
              ),
              _buildCompletedTab(completedFlights),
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
    required List<FlightEventModel> rescheduleFlights,
    required List<FlightEventModel> upcomingFlights,
  }) {
    if (upcomingFlights.isEmpty && rescheduleFlights.isEmpty) {
      return _buildEmptyState(
        title: 'No Upcoming Flights',
        subtitle: 'Book your next paragliding adventure!',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Reschedule section (yellow, at top) ──────────────
        if (rescheduleFlights.isNotEmpty) ...[
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.orange),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Colors.orange, size: 20),
                SizedBox(width: 8),
                Text(
                  'Action Required — Reschedule Pending',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...rescheduleFlights.map(
            (flight) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildRescheduleCard(flight),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Divider(),
          ),
        ],

        // ── Normal upcoming flights ──────────────────────────
        ...upcomingFlights.map(
          (flight) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildUpcomingFlightCard(flight),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // RESCHEDULE CARD
  // ─────────────────────────────────────────────

  Widget _buildRescheduleCard(FlightEventModel flight) {
    final fmt = DateFormat('EEE, dd MMM yyyy • hh:mm a');

    // originalDate is saved by admin when rescheduling
    final originalDate = flight.originalDate;
    final newDate = flight.scheduledDate;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withOpacity(0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          // ── Collapsed header ────────────────────────────────
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.event_repeat,
                color: Colors.orange, size: 22),
          ),
          title: const Text(
            'Reschedule Request',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Colors.orange,
            ),
          ),
          subtitle: originalDate != null
              ? Text(
                  fmt.format(originalDate),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                )
              : Text(
                  flight.timeRange,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
          trailing: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Tap to review',
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w600),
            ),
          ),
          // ── Expanded body ────────────────────────────────────
          children: [
            // Date comparison
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  // Original date row
                  _buildDateRow(
                    icon: Icons.flight_takeoff,
                    label: 'Original Date',
                    value: originalDate != null
                        ? fmt.format(originalDate)
                        : 'N/A',
                    color: Colors.grey[700]!,
                    strikethrough: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const SizedBox(width: 28),
                        Icon(Icons.arrow_downward,
                            size: 18, color: Colors.orange[400]),
                        const SizedBox(width: 6),
                        Text(
                          'Rescheduled to',
                          style: TextStyle(
                              fontSize: 12, color: Colors.orange[600]),
                        ),
                      ],
                    ),
                  ),
                  // New proposed date row
                  _buildDateRow(
                    icon: Icons.event_available,
                    label: 'New Date',
                    value: fmt.format(newDate),
                    color: Colors.green[700]!,
                    strikethrough: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Accept / Reject buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _handleRescheduleDecision(flight, false),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _handleRescheduleDecision(flight, true),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Accept'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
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

  Widget _buildDateRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool strikethrough,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[500],
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                  decoration: strikethrough
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // UPCOMING FLIGHT CARD (normal)
  // ─────────────────────────────────────────────

  Widget _buildUpcomingFlightCard(FlightEventModel flight) {
    final fmt = DateFormat('EEE, dd MMM yyyy');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.paragliding,
                color: Colors.green, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fmt.format(flight.scheduledDate),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  flight.timeRange,
                  style:
                      TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Confirmed',
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // COMPLETED TAB
  // ─────────────────────────────────────────────

  Widget _buildCompletedTab(List<FlightEventModel> completedFlights) {
    if (completedFlights.isEmpty) {
      return _buildEmptyState(
        title: 'No Completed Flights',
        subtitle: 'Your completed flights will appear here.',
      );
    }

    final fmt = DateFormat('EEE, dd MMM yyyy');

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: completedFlights.length,
      itemBuilder: (context, index) {
        final flight = completedFlights[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.check_circle_outline,
                      color: Colors.grey, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmt.format(flight.scheduledDate),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        flight.timeRange,
                        style: TextStyle(
                            fontSize: 13, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Completed',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────

  Widget _buildEmptyState(
      {required String title, required String subtitle}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.flight_takeoff, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Text(title,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(subtitle,
                style:
                    TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const ParaglidingScheduleScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Book New Flight'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
} 