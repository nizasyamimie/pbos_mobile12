import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../model/booking_action_model.dart';
import '../../model/booking_model.dart';
import '../../model/flight_event_model.dart';
import '../../services/booking_action_service.dart';
import '../../services/booking_service.dart';
import '../../services/flight_event_service.dart';
import '../../shared/widgets/notification_icon.dart';
import 'paragliding_schedule.dart';

class FlightsScreen extends StatefulWidget {
  const FlightsScreen({super.key});

  @override
  FlightsScreenState createState() => FlightsScreenState();
}

class FlightsScreenState extends State<FlightsScreen>
    with SingleTickerProviderStateMixin {
  final FlightEventService _flightEventService = FlightEventService();
  final BookingActionService _bookingActionService = BookingActionService();
  final BookingService _bookingService = BookingService();
  final FirebaseStorage _storage = FirebaseStorage.instance;

  late final TabController _tabController;

  // ── State ──────────────────────────────────────────────────
  List<FlightEventModel> _flights = [];
  List<Booking> _pendingBookings = [];

  // slotId → { 'date', 'startTime', 'endTime' }
  Map<String, Map<String, dynamic>> _slotCache = {};

  StreamSubscription<List<FlightEventModel>>? _flightSub;
  StreamSubscription<List<Booking>>? _pendingSub;

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent = Color(0xFF3D5AFE);
  static const _bg = Color(0xFFF5F6FA);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF9E9E9E);
  static const _textMid = Color(0xFF757575);
  static const _border = Color(0xFFE8EAF6);
  static const _green = Color(0xFF2E7D32);
  static const _greenBg = Color(0xFFE8F5E9);
  static const _orange = Color(0xFFE65100);
  static const _orangeBg = Color(0xFFFFF3E0);
  static const _red = Color(0xFFD32F2F);
  static const _redBg = Color(0xFFFFEBEE);

  // ── Timestamp-safe formatter ───────────────────────────────
  String _formatSlotDate(dynamic value) {
    if (value == null) return '';
    if (value is Timestamp) {
      return DateFormat('dd MMM yyyy').format(value.toDate());
    }
    return value.toString();
  }

  String _formatSlotTime(dynamic value) {
    if (value == null) return '';
    if (value is Timestamp) {
      return DateFormat('hh:mm a').format(value.toDate());
    }
    return value.toString();
  }

  CancellationStatus? _flightCancellationStatus(FlightEventModel flight) {
    return cancellationStatusFromWireValue(flight.cancellationStatus);
  }

  CancellationStatus? _resolvedCancellationStatus(
    FlightEventModel flight,
    BookingAction? action,
  ) {
    return action?.cancellationStatus ?? _flightCancellationStatus(flight);
  }

  bool _isCancellationTerminal(CancellationStatus? status) {
    return status == CancellationStatus.refunded ||
        status == CancellationStatus.cancelled;
  }

  bool _hasSubmittedBankDetails(CancellationStatus? status) {
    return status == CancellationStatus.bankDetailsSubmitted ||
        status == CancellationStatus.refundProcessing;
  }

  // ── Init / dispose ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });

    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    // Stream 1: approved/completed flight events
    _flightSub = _flightEventService.getCustomerFlights().listen((flights) {
      if (mounted) setState(() => _flights = flights);
    });

    // Stream 2: pending_approval + rejected bookings
    // After each emit, fetch any slot not yet in cache
    _pendingSub = _bookingService.getCustomerPendingBookingsStream(uid).listen((
      bookings,
    ) async {
      if (!mounted) return;
      setState(() => _pendingBookings = bookings);

      // Collect slotIds we haven't fetched yet
      final uncached = bookings
          .map((b) => b.slotId)
          .where((id) => id.isNotEmpty && !_slotCache.containsKey(id))
          .toSet();

      if (uncached.isEmpty) return;

      // Fetch all in parallel
      final snaps = await Future.wait(
        uncached.map(
          (id) => FirebaseFirestore.instance.collection('slots').doc(id).get(),
        ),
      );

      final newEntries = <String, Map<String, dynamic>>{};
      for (final snap in snaps) {
        if (snap.exists) newEntries[snap.id] = snap.data()!;
      }

      if (mounted) setState(() => _slotCache.addAll(newEntries));
    });
  }

  @override
  void dispose() {
    _flightSub?.cancel();
    _pendingSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  // ── Slot helper ────────────────────────────────────────────
  Map<String, dynamic>? _getSlot(String slotId) {
    if (slotId.isEmpty) return null;
    return _slotCache[slotId];
  }

  // ── Derived lists ──────────────────────────────────────────
  List<FlightEventModel> get _rescheduleFlights => _flights
      .where((f) => f.status == FlightStatus.reschedulePendingCustomer)
      .toList();

  List<FlightEventModel> get _weatherCheckFlights => _flights
      .where(
        (f) =>
            f.status == FlightStatus.weatherCheck &&
            f.currentCancelActionId == null,
      )
      .toList();

  List<FlightEventModel> get _adminCancellationFlights => _flights
      .where(
        (f) =>
            f.currentCancelActionId != null &&
            f.status != FlightStatus.cancelled &&
            !_isCancellationTerminal(_flightCancellationStatus(f)),
      )
      .toList();

  List<FlightEventModel> get _upcomingFlights => _flights
      .where(
        (f) =>
            (f.status == FlightStatus.approved ||
                f.status == FlightStatus.readyForFlight) &&
            f.currentCancelActionId == null,
      )
      .toList();

  List<FlightEventModel> get _completedFlights => _flights
      .where(
        (f) =>
            f.status == FlightStatus.completed ||
            (f.status == FlightStatus.cancelled &&
                f.refundStatus == 'approved'),
      )
      .toList();

  int get _totalPendingCount =>
      _pendingBookings.length +
      _rescheduleFlights.length +
      _weatherCheckFlights.length +
      _adminCancellationFlights.length;

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      floatingActionButton: _buildFAB(),
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [_buildAppBar()],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildPendingTab(),
            _buildUpcomingTab(),
            _buildCompletedTab(),
          ],
        ),
      ),
    );
  }

  // ── App bar ────────────────────────────────────────────────
  Widget _buildAppBar() {
    final upcomingCount = _upcomingFlights.length + _rescheduleFlights.length;
    final completedCount = _completedFlights.length;

    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      elevation: 0,
      backgroundColor: _indigo,
      automaticallyImplyLeading: false,
      actions: const [
        NotificationBadgeIcon(iconColor: Colors.white),
        SizedBox(width: 8),
      ],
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
                    '     Your Flights',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$upcomingCount upcoming · ${completedCount} completed',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 13,
                    ),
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Pending'),
                if (_totalPendingCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade600,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$_totalPendingCount',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Tab(text: 'Upcoming ($upcomingCount)'),
          Tab(text: 'Completed ($completedCount)'),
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

  // ── PENDING TAB ────────────────────────────────────────────
  Widget _buildPendingTab() {
    final hasPending =
        _pendingBookings.isNotEmpty ||
        _rescheduleFlights.isNotEmpty ||
        _weatherCheckFlights.isNotEmpty ||
        _adminCancellationFlights.isNotEmpty;

    if (!hasPending) {
      return _buildEmpty(
        icon: Icons.hourglass_empty_rounded,
        title: 'No pending actions',
        subtitle: 'Your pending bookings will appear here',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        if (_rescheduleFlights.isNotEmpty) ...[
          _sectionLabel('RESCHEDULE PENDING'),
          const SizedBox(height: 10),
          ..._rescheduleFlights.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildRescheduleCard(f),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_weatherCheckFlights.isNotEmpty) ...[
          _sectionLabel('WEATHER CHECK'),
          const SizedBox(height: 10),
          ..._weatherCheckFlights.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildWeatherCheckCard(f),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_adminCancellationFlights.isNotEmpty) ...[
          _sectionLabel('CANCELLATION PENDING'),
          const SizedBox(height: 10),
          ..._adminCancellationFlights.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildAdminCancellationCard(f),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_pendingBookings.isNotEmpty) ...[
          _sectionLabel('BOOKING REQUESTS'),
          const SizedBox(height: 10),
          ..._pendingBookings.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: b.status == 'rejected'
                  ? _buildRejectedBookingCard(b)
                  : _buildPendingApprovalCard(b),
            ),
          ),
        ],
      ],
    );
  }

  // ── Pending approval card ──────────────────────────────────
  Widget _buildPendingApprovalCard(Booking booking) {
    final slot = _getSlot(booking.slotId);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withOpacity(0.3), width: 1.5),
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
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.pending_actions_rounded,
                    color: _accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Booking Submitted',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                      Text(
                        'Waiting for admin approval',
                        style: TextStyle(fontSize: 11, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: _accent.withOpacity(0.3)),
                  ),
                  child: const Text(
                    'PENDING',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: _accent,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Container(height: 1, color: _border),
            const SizedBox(height: 12),

            // Customer name
            _infoRow(Icons.person_rounded, booking.name),

            // ── Slot details ───────────────────────────────
            if (slot != null) ...[
              const SizedBox(height: 6),
              _infoRow(Icons.event_rounded, _formatSlotDate(slot['date'])),
              const SizedBox(height: 6),
              _infoRow(
                Icons.access_time_rounded,
                '${_formatSlotTime(slot['startTime'])} – ${_formatSlotTime(slot['endTime'])}',
              ),
            ] else ...[
              const SizedBox(height: 6),
              Row(
                children: const [
                  Icon(Icons.event_rounded, size: 13, color: _textGrey),
                  SizedBox(width: 7),
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: _textGrey,
                    ),
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Loading slot info…',
                    style: TextStyle(fontSize: 13, color: _textGrey),
                  ),
                ],
              ),
            ],

            if (booking.paymentProofUrl != null) ...[
              const SizedBox(height: 6),
              _infoRow(
                Icons.check_circle_rounded,
                'Payment proof uploaded',
                iconColor: _green,
              ),
            ],

            const SizedBox(height: 12),
            // Status indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: _accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Admin is reviewing your booking — you\'ll be notified',
                      style: TextStyle(fontSize: 12, color: _accent),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Rejected booking card ──────────────────────────────────
  // ── Customer pending cancellation card for admin-initiated cancel requests
  Widget _buildAdminCancellationCard(FlightEventModel flight) {
    return FutureBuilder<BookingAction?>(
      future: _bookingActionService.getPendingActionForFlight(flight.id),
      builder: (context, snapshot) {
        final action = snapshot.data;
        final cancellationStatus = _resolvedCancellationStatus(flight, action);
        final hasSubmittedBankDetails = _hasSubmittedBankDetails(
          cancellationStatus,
        );
        final accentColor = hasSubmittedBankDetails ? _green : _red;
        final accentBg = hasSubmittedBankDetails ? _greenBg : _redBg;
        final cardTitle = hasSubmittedBankDetails
            ? 'Bank Details Submitted'
            : 'Flight Cancelled by Admin';
        final cardMessage = hasSubmittedBankDetails
            ? 'Your refund is being processed. We will notify you once completed.'
            : 'This flight was cancelled due to unsafe weather. Accept the cancellation for a full refund.';
        final badgeText = hasSubmittedBankDetails
            ? 'PROCESSING'
            : 'ACTION NEEDED';

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accentColor.withOpacity(0.25),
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: accentBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        hasSubmittedBankDetails
                            ? Icons.payments_outlined
                            : Icons.cancel_outlined,
                        color: accentColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cardTitle,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                          Text(
                            cardMessage,
                            style: const TextStyle(
                              fontSize: 11,
                              color: _textGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentBg,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: accentColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: _border),
                const SizedBox(height: 12),
                _infoRow(
                  Icons.calendar_today_rounded,
                  DateFormat('EEE, dd MMM yyyy').format(flight.scheduledDate),
                ),
                const SizedBox(height: 6),
                _infoRow(Icons.access_time_rounded, flight.timeRange),
                if (snapshot.connectionState == ConnectionState.waiting) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ] else if (action == null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Cancellation details unavailable. Please refresh.',
                    style: TextStyle(color: Colors.black87),
                  ),
                ] else ...[
                  if (action.cancellationData?.cancellationReason != null &&
                      action
                          .cancellationData!
                          .cancellationReason
                          .isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _infoRow(
                      Icons.notes_rounded,
                      action.cancellationData!.cancellationReason,
                    ),
                  ],
                  if (action.cancellationData?.refundCalculated != null) ...[
                    const SizedBox(height: 12),
                    _infoRow(
                      Icons.attach_money_rounded,
                      'Full refund: RM ${action.cancellationData!.refundCalculated.estimatedRefundAmount.toStringAsFixed(2)}',
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (hasSubmittedBankDetails)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _greenBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _green.withOpacity(0.25)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: _green,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your refund is being processed. We will notify you once completed.',
                              style: TextStyle(
                                fontSize: 12,
                                color: _textDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () =>
                            _handleAcceptAdminCancellation(flight, action.id),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Accept Cancellation'),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleAcceptAdminCancellation(
    FlightEventModel flight,
    String actionId,
  ) async {
    final bankAccountDetails = await _showBankDetailsDialog();
    if (bankAccountDetails == null) return;

    try {
      await _bookingActionService.addBankDetailsToCancellationAction(
        actionId: actionId,
        bankAccountDetails: bankAccountDetails,
      );

      if (!mounted) return;
      _showSnackbar('Bank details submitted. Your refund is being processed.');
      _loadData();
    } catch (e) {
      if (!mounted) return;
      _showSnackbar('Failed to submit bank details: $e', isError: true);
    }
  }

  Future<String?> _showBankDetailsDialog() {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const _RefundBankDetailsDialog(
        title: 'Bank Details for Refund',
        description: 'Enter your bank details so admin can process the refund.',
        submitLabel: 'Submit',
        submitColor: _red,
        textMidColor: _textMid,
      ),
    );
  }

  void _loadData() {
    if (!mounted) return;
    setState(() {});
  }

  Widget _buildRejectedBookingCard(Booking booking) {
    final slot = _getSlot(booking.slotId);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _red.withOpacity(0.35), width: 1.5),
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
                    color: _redBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.error_rounded, color: _red, size: 18),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Booking Requires Attention',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _red,
                        ),
                      ),
                      Text(
                        'Please re-upload payment or cancel',
                        style: TextStyle(fontSize: 11, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _redBg,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: _red.withOpacity(0.3)),
                  ),
                  child: const Text(
                    'ACTION NEEDED',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: _red,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Container(height: 1, color: _border),
            const SizedBox(height: 12),

            // Customer name
            _infoRow(Icons.person_rounded, booking.name),

            // ── Slot details ───────────────────────────────
            if (slot != null) ...[
              const SizedBox(height: 6),
              _infoRow(Icons.event_rounded, _formatSlotDate(slot['date'])),
              const SizedBox(height: 6),
              _infoRow(
                Icons.access_time_rounded,
                '${_formatSlotTime(slot['startTime'])} – ${_formatSlotTime(slot['endTime'])}',
              ),
            ] else ...[
              const SizedBox(height: 6),
              Row(
                children: const [
                  Icon(Icons.event_rounded, size: 13, color: _textGrey),
                  SizedBox(width: 7),
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: _textGrey,
                    ),
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Loading slot info…',
                    style: TextStyle(fontSize: 13, color: _textGrey),
                  ),
                ],
              ),
            ],

            // Rejection reason
            if (booking.rejectionReason != null &&
                booking.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _redBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reason from admin:',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _red,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.rejectionReason!,
                      style: const TextStyle(fontSize: 13, color: _red),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _handleCancelRejectedBooking(booking),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _red,
                      side: const BorderSide(color: _red),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel Booking',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleReuploadPayment(booking),
                    icon: const Icon(Icons.upload_rounded, size: 16),
                    label: const Text(
                      'Re-upload Payment',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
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

  // ── Upcoming tab ───────────────────────────────────────────
  Widget _buildUpcomingTab() {
    if (_rescheduleFlights.isEmpty && _upcomingFlights.isEmpty) {
      return _buildEmpty(
        icon: Icons.flight_takeoff_rounded,
        title: 'No upcoming flights',
        subtitle: 'Tap + to book your first flight',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        if (_rescheduleFlights.isNotEmpty) ...[
          _sectionLabel('RESCHEDULE PENDING'),
          const SizedBox(height: 10),
          ..._rescheduleFlights.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildRescheduleCard(f),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (_upcomingFlights.isNotEmpty) ...[
          _sectionLabel('UPCOMING'),
          const SizedBox(height: 10),
          ..._upcomingFlights.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildUpcomingFlightCard(f),
            ),
          ),
        ],
      ],
    );
  }

  // ── Reschedule card ────────────────────────────────────────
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
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _orangeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.hourglass_top_rounded,
                    color: _orange,
                    size: 18,
                  ),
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
                    horizontal: 9,
                    vertical: 4,
                  ),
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
            _infoRow(
              Icons.calendar_today_rounded,
              fmt.format(flight.scheduledDate),
            ),
            const SizedBox(height: 6),
            _infoRow(Icons.access_time_rounded, flight.timeRange),
            if (flight.rescheduleReason != null &&
                flight.rescheduleReason!.isNotEmpty) ...[
              const SizedBox(height: 6),
              _infoRow(Icons.notes_rounded, flight.rescheduleReason!),
            ],
            const SizedBox(height: 14),
            _buildRescheduleActionRow(flight),
          ],
        ),
      ),
    );
  }

  Widget _buildRescheduleActionRow(FlightEventModel flight) {
    return FutureBuilder<BookingAction?>(
      future: _bookingActionService.getCurrentRescheduleAction(flight.id),
      builder: (context, snapshot) {
        final action = snapshot.data;
        final currentUser = FirebaseAuth.instance.currentUser;
        final isCustomerRequest =
            action != null &&
            currentUser != null &&
            action.requestedBy == currentUser.uid;

        return Row(
          children: [
            if (!isCustomerRequest) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _handleRejectReschedule(flight),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _red,
                    side: const BorderSide(color: _red),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Reject',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: ElevatedButton(
                onPressed: () => _openRescheduleCalendar(flight),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Choose New Time',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWeatherCheckCard(FlightEventModel flight) {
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.cloud_queue_rounded,
                    color: Color(0xFF1976D2),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Weather Check',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Approved and waiting for weather confirmation',
                        style: TextStyle(fontSize: 11, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFF1976D2).withOpacity(0.3),
                    ),
                  ),
                  child: const Text(
                    'WEATHER',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1976D2),
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 1, color: _border),
            const SizedBox(height: 12),
            _infoRow(
              Icons.calendar_today_rounded,
              fmt.format(flight.scheduledDate),
            ),
            const SizedBox(height: 6),
            _infoRow(Icons.access_time_rounded, flight.timeRange),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Approved and waiting for weather confirmation.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0D47A1),
                ),
              ),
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Reschedule',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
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

  // ── Upcoming flight card ───────────────────────────────────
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
                        DateFormat(
                          'MMM',
                        ).format(flight.scheduledDate).toUpperCase(),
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
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 12,
                            color: _textGrey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            flight.timeRange,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textGrey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isReady ? _greenBg : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: (isReady ? _green : _accent).withOpacity(0.3),
                    ),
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
            if (flight.assignedPilotId != null)
              FutureBuilder<String>(
                future: _flightEventService.getPilotName(
                  flight.assignedPilotId!,
                ),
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Reschedule',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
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

  // ── Completed tab ──────────────────────────────────────────
  Widget _buildCompletedTab() {
    final flights = _completedFlights;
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
        final isRefundApproved =
            flight.status == FlightStatus.cancelled &&
            flight.refundStatus == 'approved';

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
                        DateFormat(
                          'MMM',
                        ).format(flight.scheduledDate).toUpperCase(),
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
                        isRefundApproved
                            ? 'Refund Approved'
                            : fmt.format(flight.scheduledDate),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            isRefundApproved
                                ? Icons.payments_outlined
                                : Icons.access_time_rounded,
                            size: 12,
                            color: _textGrey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isRefundApproved
                                ? 'RM ${(flight.refundApprovedAmount ?? 0).toStringAsFixed(2)} refunded'
                                : flight.timeRange,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textGrey,
                            ),
                          ),
                        ],
                      ),
                      if (isRefundApproved) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.event_rounded,
                              size: 12,
                              color: _textGrey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              fmt.format(flight.scheduledDate),
                              style: const TextStyle(
                                fontSize: 12,
                                color: _textGrey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isRefundApproved ? _orangeBg : _greenBg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isRefundApproved
                            ? Icons.payments_outlined
                            : Icons.check_circle_outline_rounded,
                        size: 11,
                        color: isRefundApproved ? _orange : _green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isRefundApproved ? 'REFUND' : 'DONE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isRefundApproved ? _orange : _green,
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

  // ── Action handlers ────────────────────────────────────────

  Future<void> _handleReuploadPayment(Booking booking) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final file = File(picked.path);
      final fileName =
          'payment_proofs/${booking.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final task = _storage.ref(fileName).putFile(file);
      final snap = await task;
      final url = await snap.ref.getDownloadURL();

      await _bookingService.resubmitWithNewPaymentProof(
        bookingId: booking.id,
        newPaymentProofUrl: url,
        customerName: booking.name,
        flightDateDisplay: 'your scheduled flight',
      );

      if (mounted) Navigator.pop(context);
      _showSnackbar('Payment proof submitted! Admin will review again.');
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnackbar('Failed to upload: $e', isError: true);
    }
  }

  Future<void> _handleCancelRejectedBooking(Booking booking) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.cancel_rounded,
      iconColor: _red,
      title: 'Cancel Booking',
      body:
          'Are you sure you want to cancel this booking? This cannot be undone.',
      confirmLabel: 'Yes, Cancel',
      confirmColor: _red,
    );
    if (confirmed != true) return;

    // Check if widget is still mounted before proceeding
    if (!mounted) return;

    try {
      await _bookingService.cancelRejectedBookingByCustomer(
        bookingId: booking.id,
        customerName: booking.name,
      );

      // Check mounted after async operation completes
      if (!mounted) return;

      _showSnackbar('Booking cancelled successfully.');
    } catch (e) {
      // Check mounted before showing error snackbar
      if (!mounted) return;
      _showSnackbar('Failed to cancel: $e', isError: true);
    }
  }

  Future<void> _openRescheduleCalendar(FlightEventModel flight) async {
    try {
      final action = await _bookingActionService.getCurrentRescheduleAction(
        flight.id,
      );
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
        _showSnackbar(
          'Reschedule request cannot proceed at this time.',
          isError: true,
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

    // Check if widget is still mounted before proceeding
    if (!mounted) return;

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

      // Check mounted after async operation completes
      if (!mounted) return;

      _showSnackbar('Reschedule request sent to admin.');
    } catch (e) {
      // Check mounted before showing error snackbar
      if (!mounted) return;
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

    // Check if widget is still mounted before proceeding
    if (!mounted) return;

    final bankAccountDetails = await _showCancelFlightDialog();
    if (bankAccountDetails == null) return;

    // Check if widget is still mounted before proceeding
    if (!mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _bookingActionService.createCancellationAction(
        flightEventId: event.id,
        bookingId: event.bookingId,
        customerId: user.uid,
        cancellationReason: 'Customer rejected reschedule request',
        bankAccountDetails: bankAccountDetails,
        isRescheduleRejection: true,
      );

      // Check mounted after first async operation
      if (!mounted) return;

      await _flightEventService.respondToReschedule(
        eventId: event.id,
        accept: false,
      );

      // Check mounted after second async operation
      if (!mounted) return;

      _showSnackbar(
        'Cancellation request sent. Refund will be reviewed.',
        isError: true,
      );
    } catch (e) {
      // Check mounted before showing error snackbar
      if (!mounted) return;
      _showSnackbar('Something went wrong: $e', isError: true);
    }
  }

  Future<void> _handleCancelFlight(FlightEventModel flight) async {
    final bankAccountDetails = await _showCancelFlightDialog();
    if (bankAccountDetails == null) return;

    // Check if widget is still mounted and context is still valid before proceeding
    if (!mounted || !context.mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Show loading indicator
      if (mounted && context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: CircularProgressIndicator()),
        );
      }

      await _bookingActionService.createCancellationAction(
        flightEventId: flight.id,
        bookingId: flight.bookingId,
        customerId: user.uid,
        cancellationReason: 'Customer requested cancellation',
        bankAccountDetails: bankAccountDetails,
      );

      // Check mounted again after async operation completes
      if (!mounted || !context.mounted) return;

      // Dismiss loading dialog
      Navigator.pop(context);

      _showSnackbar(
        'Flight cancelled. Refund will be processed.',
        isError: true,
      );
    } catch (e) {
      // Check mounted before showing error dialog
      if (!mounted || !context.mounted) return;

      // Dismiss loading dialog
      try {
        Navigator.pop(context);
      } catch (_) {}

      _showSnackbar('Something went wrong: $e', isError: true);
    }
  }

  // ── Shared helpers ─────────────────────────────────────────

  Future<String?> _showCancelFlightDialog() {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const _RefundBankDetailsDialog(
        title: 'Cancel Flight',
        description:
            'Are you sure you want to cancel this flight? A refund will be processed.',
        submitLabel: 'Confirm Cancel',
        submitColor: _red,
        textMidColor: _textMid,
      ),
    );
  }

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

  Widget _infoRow(IconData icon, String text, {Color? iconColor}) {
    return Row(
      children: [
        Icon(icon, size: 13, color: iconColor ?? _textGrey),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: _textMid),
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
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
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: _border),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                body,
                style: const TextStyle(
                  fontSize: 13,
                  color: _textMid,
                  height: 1.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _textMid,
                        side: const BorderSide(color: _border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: Text(
                        confirmLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: isError
                  ? const Color(0xFFEF5350)
                  : const Color(0xFF4CAF50),
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFF1A1A2E),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(days: 1),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () => messenger.hideCurrentSnackBar(),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _RefundBankDetailsDialog extends StatefulWidget {
  const _RefundBankDetailsDialog({
    required this.title,
    required this.description,
    required this.submitLabel,
    required this.submitColor,
    required this.textMidColor,
  });

  final String title;
  final String description;
  final String submitLabel;
  final Color submitColor;
  final Color textMidColor;

  @override
  State<_RefundBankDetailsDialog> createState() =>
      _RefundBankDetailsDialogState();
}

class _RefundBankDetailsDialogState extends State<_RefundBankDetailsDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _closeWithResult(String? result) {
    FocusScope.of(context).unfocus();
    Navigator.pop(context, result);
  }

  void _submit() {
    final details = _controller.text.trim();
    if (details.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your bank account details'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    _closeWithResult(details);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.55,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.description,
                style: TextStyle(
                  fontSize: 13,
                  color: widget.textMidColor,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Bank details for refund',
                  hintText: 'Example: Maybank, Nur Aina, 1234567890',
                  helperText: 'Enter bank name, account holder, and number',
                  border: OutlineInputBorder(),
                ),
                minLines: 3,
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _closeWithResult(null),
          child: const Text('Go Back'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.submitColor,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}
