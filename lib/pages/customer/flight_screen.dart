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
  final FlightEventService _flightEventService = FlightEventService();
  final BookingActionService _bookingActionService = BookingActionService();
  late final TabController _tabController;

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _textMid   = Color(0xFF757575);
  static const _border    = Color(0xFFE8EAF6);
  static const _green     = Color(0xFF2E7D32);
  static const _greenBg   = Color(0xFFE8F5E9);
  static const _orange    = Color(0xFFE65100);
  static const _orangeBg  = Color(0xFFFFF3E0);
  static const _red       = Color(0xFFD32F2F);
  static const _redBg     = Color(0xFFFFEBEE);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      floatingActionButton: _buildFAB(),
      body: StreamBuilder<List<FlightEventModel>>(
        stream: _flightEventService.getCustomerFlights(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState('${snapshot.error}');
          }

          final all = snapshot.data ?? [];
          final reschedule = all
              .where((f) =>
                  f.status == FlightStatus.reschedulePendingCustomer)
              .toList();
          final upcoming = all
              .where((f) =>
                  f.status == FlightStatus.approved ||
                  f.status == FlightStatus.readyForFlight)
              .toList();
          final completed = all
              .where((f) => f.status == FlightStatus.completed)
              .toList();

          return NestedScrollView(
            headerSliverBuilder: (_, __) => [
              _buildAppBar(upcoming, completed, reschedule)
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildUpcomingTab(
                    rescheduleFlights: reschedule,
                    upcomingFlights: upcoming),
                _buildCompletedTab(completed),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── App bar ───────────────────────────────────────────────
  Widget _buildAppBar(
    List<FlightEventModel> upcoming,
    List<FlightEventModel> completed,
    List<FlightEventModel> reschedule,
  ) {
    final total = upcoming.length + reschedule.length;
    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      elevation: 0,
      backgroundColor: _indigo,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_indigo, _indigoMid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Flights',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$total upcoming · ${completed.length} completed',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withOpacity(0.55),
        labelStyle: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.2),
        unselectedLabelStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
        tabs: [
          Tab(text: 'Upcoming ($total)'),
          Tab(text: 'Completed (${completed.length})'),
        ],
      ),
    );
  }

  // ── FAB ───────────────────────────────────────────────────
  Widget _buildFAB() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_indigo, _indigoMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _indigo.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FloatingActionButton(
        backgroundColor: Colors.transparent,
        elevation: 0,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ParaglidingScheduleScreen()),
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
      ),
    );
  }

  // ── Upcoming tab ──────────────────────────────────────────
  Widget _buildUpcomingTab({
    required List<FlightEventModel> rescheduleFlights,
    required List<FlightEventModel> upcomingFlights,
  }) {
    if (rescheduleFlights.isEmpty && upcomingFlights.isEmpty) {
      return _buildEmpty(
        icon: Icons.flight_takeoff_rounded,
        title: 'No upcoming flights',
        subtitle: 'Tap + to book your first flight',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        if (rescheduleFlights.isNotEmpty) ...[
          _sectionLabel('RESCHEDULE PENDING'),
          const SizedBox(height: 10),
          ...rescheduleFlights.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildRescheduleCard(f),
              )),
          const SizedBox(height: 8),
        ],
        if (upcomingFlights.isNotEmpty) ...[
          _sectionLabel('UPCOMING'),
          const SizedBox(height: 10),
          ...upcomingFlights.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildUpcomingFlightCard(f),
              )),
        ],
      ],
    );
  }

  // ── Reschedule card ───────────────────────────────────────
  Widget _buildRescheduleCard(FlightEventModel flight) {
    final fmt = DateFormat('EEE, dd MMM yyyy');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _orange.withOpacity(0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _orangeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.hourglass_top_rounded,
                      color: _orange, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reschedule Requested',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _orange,
                        ),
                      ),
                      const Text(
                        'Choose a new slot to confirm',
                        style: TextStyle(fontSize: 11, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _orangeBg,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: _orange.withOpacity(0.3)),
                  ),
                  child: const Text(
                    'PENDING',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: _orange,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Container(height: 1, color: _border),
            const SizedBox(height: 12),

            // Info rows
            _infoRow(Icons.calendar_today_rounded,
                fmt.format(flight.scheduledDate)),
            const SizedBox(height: 6),
            _infoRow(Icons.access_time_rounded, flight.timeRange),
            if (flight.rescheduleReason != null &&
                flight.rescheduleReason!.isNotEmpty) ...[
              const SizedBox(height: 6),
              _infoRow(Icons.notes_rounded, flight.rescheduleReason!),
            ],

            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _handleRejectReschedule(flight),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _red,
                      side: const BorderSide(color: _red),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Reject',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _openRescheduleCalendar(flight),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Choose New Time',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Upcoming flight card ──────────────────────────────────
  Widget _buildUpcomingFlightCard(FlightEventModel flight) {
    final fmt = DateFormat('EEE, dd MMM yyyy');
    final isReady = flight.status == FlightStatus.readyForFlight;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date row + status badge
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isReady ? _greenBg : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('dd').format(flight.scheduledDate),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isReady ? _green : _accent,
                          height: 1,
                        ),
                      ),
                      Text(
                        DateFormat('MMM')
                            .format(flight.scheduledDate)
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: isReady ? _green : _accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmt.format(flight.scheduledDate),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(children: [
                        const Icon(Icons.access_time_rounded,
                            size: 12, color: _textGrey),
                        const SizedBox(width: 4),
                        Text(flight.timeRange,
                            style: const TextStyle(
                                fontSize: 12, color: _textGrey)),
                      ]),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isReady ? _greenBg : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                        color: (isReady ? _green : _accent)
                            .withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isReady ? _green : _accent,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isReady ? 'READY' : 'APPROVED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isReady ? _green : _accent,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Container(height: 1, color: _border),
            const SizedBox(height: 12),

            // Pilot row
            if (flight.assignedPilotId != null)
              FutureBuilder<String>(
                future: _flightEventService
                    .getPilotName(flight.assignedPilotId!),
                builder: (context, snapshot) {
                  final name = snapshot.data ?? '...';
                  return _infoRow(Icons.flight_takeoff_rounded, 'Pilot: $name');
                },
              ),

            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _requestReschedule(flight),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _accent,
                      side: const BorderSide(color: _accent),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Reschedule',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _handleCancelFlight(flight),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _red,
                      side: const BorderSide(color: _red),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Completed tab ─────────────────────────────────────────
  Widget _buildCompletedTab(List<FlightEventModel> flights) {
    if (flights.isEmpty) {
      return _buildEmpty(
        icon: Icons.check_circle_outline_rounded,
        title: 'No completed flights',
        subtitle: 'Completed flights will appear here',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: flights.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final flight = flights[i];
        final fmt = DateFormat('EEE, dd MMM yyyy');

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('dd').format(flight.scheduledDate),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _textMid,
                          height: 1,
                        ),
                      ),
                      Text(
                        DateFormat('MMM')
                            .format(flight.scheduledDate)
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: _textMid,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmt.format(flight.scheduledDate),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _textDark),
                      ),
                      const SizedBox(height: 3),
                      Row(children: [
                        const Icon(Icons.access_time_rounded,
                            size: 12, color: _textGrey),
                        const SizedBox(width: 4),
                        Text(flight.timeRange,
                            style: const TextStyle(
                                fontSize: 12, color: _textGrey)),
                      ]),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _greenBg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.check_circle_outline_rounded,
                          size: 11, color: _green),
                      SizedBox(width: 4),
                      Text(
                        'DONE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _green,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Shared helpers ────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
        color: _textMid,
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 13, color: _textGrey),
        const SizedBox(width: 7),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 13, color: _textMid)),
        ),
      ],
    );
  }

  Widget _buildEmpty(
      {required IconData icon,
      required String title,
      required String subtitle}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: _accent, size: 34),
          ),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(fontSize: 13, color: _textGrey)),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _redBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: _red, size: 34),
          ),
          const SizedBox(height: 16),
          const Text('Something went wrong',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 6),
          Text(message,
              style: const TextStyle(fontSize: 12, color: _textGrey),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // ── Action methods (logic unchanged) ──────────────────────
  Future<void> _openRescheduleCalendar(FlightEventModel flight) async {
    try {
      final action = await _bookingActionService
          .getCurrentRescheduleAction(flight.id);
      if (action == null) {
        _showSnackbar('No reschedule request found.', isError: true);
        return;
      }
      if (action.status == BookingActionStatus.pendingAdminReview) {
        _showSnackbar('Your reschedule request is pending admin approval.');
        return;
      }
      if (action.status == BookingActionStatus.rejected) {
        _showSnackbar('Your reschedule request was rejected.', isError: true);
        return;
      }
      if (action.status != BookingActionStatus.approved) {
        _showSnackbar('Reschedule request cannot proceed at this time.',
            isError: true);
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
      _showSnackbar('Failed to open reschedule calendar: $e', isError: true);
    }
  }

  Future<void> _requestReschedule(FlightEventModel flight) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.event_repeat_rounded,
      iconColor: _accent,
      title: 'Request Reschedule',
      body: 'Send a reschedule request to the admin?',
      confirmLabel: 'Send Request',
      confirmColor: _accent,
    );
    if (confirmed != true) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');
      await _bookingActionService.createRescheduleAction(
        flightEventId: flight.id,
        bookingId: flight.bookingId,
        customerId: user.uid,
        requestedNewDate: Timestamp.fromDate(flight.scheduledDate),
        requestedTimeSlot: flight.timeRange,
        rescheduleReason: 'Customer requested reschedule',
      );
      _showSnackbar('Reschedule request sent to admin.');
    } catch (e) {
      _showSnackbar('Failed to request reschedule: $e', isError: true);
    }
  }

  Future<void> _handleRejectReschedule(FlightEventModel event) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.info_outline_rounded,
      iconColor: _orange,
      title: 'Cancel & Refund',
      body:
          'By rejecting this reschedule, your booking will be cancelled and a refund will be issued.',
      confirmLabel: 'Confirm Cancel',
      confirmColor: _red,
    );
    if (confirmed != true) return;
    try {
      await _flightEventService.respondToReschedule(
          eventId: event.id, accept: false);
      _showSnackbar('Reschedule rejected. Refund will be processed.',
          isError: true);
    } catch (e) {
      _showSnackbar('Something went wrong: $e', isError: true);
    }
  }

  Future<void> _handleCancelFlight(FlightEventModel flight) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.warning_amber_rounded,
      iconColor: _red,
      title: 'Cancel Flight',
      body:
          'Are you sure you want to cancel this flight? A refund will be processed.',
      confirmLabel: 'Confirm Cancel',
      confirmColor: _red,
    );
    if (confirmed != true) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');
      await _bookingActionService.createCancellationAction(
        flightEventId: flight.id,
        bookingId: flight.bookingId,
        customerId: user.uid,
        cancellationReason: 'Customer requested cancellation',
      );
      _showSnackbar('Flight cancelled. Refund will be processed.',
          isError: true);
    } catch (e) {
      _showSnackbar('Something went wrong: $e', isError: true);
    }
  }

  // ── Dialog helper ─────────────────────────────────────────
  Future<bool?> _showConfirmDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String body,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _textDark)),
              ]),
            ),
            Container(height: 1, color: _border),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(body,
                  style:
                      const TextStyle(fontSize: 13, color: _textMid, height: 1.5)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _textMid,
                      side: const BorderSide(color: _border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text('Go Back'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: confirmColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: Text(confirmLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  // ── Snackbar helper ───────────────────────────────────────
  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: isError ? const Color(0xFFEF5350) : const Color(0xFF4CAF50),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: const Color(0xFF1A1A2E),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}