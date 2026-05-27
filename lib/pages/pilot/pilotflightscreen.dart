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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() => setState(() {}));
    _loadPilotId();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPilotId() async {
    final uid = authService.currentUser?.uid;
    if (uid != null) {
      final pilot = await pilotService.getPilotByUid(uid);
      if (mounted) setState(() => _pilotId = pilot?.id);
    }
  }

  // ── Status config ──────────────────────────────────────────
  _StatusCfg _statusCfg(FlightStatus status) {
    switch (status) {
      case FlightStatus.readyForFlight:
        return const _StatusCfg(
          label: 'READY',
          color: Color(0xFF2E7D32),
          bg: Color(0xFFE8F5E9),
          icon: Icons.flight_takeoff_rounded,
        );
      case FlightStatus.waitingEquipmentCheck:
        return const _StatusCfg(
          label: 'EQUIPMENT CHECK',
          color: Color(0xFF6A1B9A),
          bg: Color(0xFFF3E5F5),
          icon: Icons.build_circle_outlined,
        );
      case FlightStatus.completed:
        return const _StatusCfg(
          label: 'COMPLETED',
          color: Color(0xFF757575),
          bg: Color(0xFFF5F5F5),
          icon: Icons.check_circle_outline_rounded,
        );
      default:
        return _StatusCfg(
          label: status.name.replaceAll('_', ' ').toUpperCase(),
          color: _textGrey,
          bg: const Color(0xFFF5F5F5),
          icon: Icons.info_outline_rounded,
        );
    }
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final uid = authService.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: Text('Not logged in')),
      );
    }

    if (_pilotId == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: CircularProgressIndicator(color: _accent, strokeWidth: 2.5),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      body: StreamBuilder<List<FlightEventModel>>(
        stream: flightEventService.getFlightEventsByPilot(_pilotId!),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState('${snapshot.error}');
          }

          final all = snapshot.data ?? [];
          final upcoming = all
              .where((f) =>
                  f.status == FlightStatus.readyForFlight ||
                  f.status == FlightStatus.waitingEquipmentCheck)
              .toList();
          final completed =
              all.where((f) => f.status == FlightStatus.completed).toList();

          return NestedScrollView(
            headerSliverBuilder: (_, __) => [_buildAppBar(upcoming, completed)],
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildTab(upcoming, isCompleted: false),
                _buildTab(completed, isCompleted: true),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── App bar with tabs ─────────────────────────────────────
  Widget _buildAppBar(
    List<FlightEventModel> upcoming,
    List<FlightEventModel> completed,
  ) {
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
                    'My Flights',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${upcoming.length} upcoming · ${completed.length} completed',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65), fontSize: 13),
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
        unselectedLabelStyle: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w400),
        tabs: [
          Tab(text: 'Upcoming (${upcoming.length})'),
          Tab(text: 'Completed (${completed.length})'),
        ],
      ),
    );
  }

  // ── Tab content ───────────────────────────────────────────
  Widget _buildTab(List<FlightEventModel> flights,
      {required bool isCompleted}) {
    if (flights.isEmpty) {
      return _buildEmpty(isCompleted: isCompleted);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: flights.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _buildFlightCard(flights[i]),
    );
  }

  // ── Flight card ───────────────────────────────────────────
  Widget _buildFlightCard(FlightEventModel flight) {
    final cfg = _statusCfg(flight.status);
    final isReady = flight.status == FlightStatus.readyForFlight;
    final isCompleted = flight.status == FlightStatus.completed;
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
            // ── Top row: date + status ───────────────────────
            Row(
              children: [
                // Date block
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: cfg.bg,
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
                          color: cfg.color,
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
                          color: cfg.color,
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
                          const Icon(Icons.access_time_rounded,
                              size: 12, color: _textGrey),
                          const SizedBox(width: 4),
                          Text(flight.timeRange,
                              style: const TextStyle(
                                  fontSize: 12, color: _textGrey)),
                        ],
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: cfg.bg,
                    borderRadius: BorderRadius.circular(99),
                    border:
                        Border.all(color: cfg.color.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(cfg.icon, size: 11, color: cfg.color),
                      const SizedBox(width: 4),
                      Text(
                        cfg.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: cfg.color,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(height: 1, color: _border),
            ),

            // ── Info row: customer + notes ───────────────────
            Row(
              children: [
                const Icon(Icons.person_outline_rounded,
                    size: 14, color: _textGrey),
                const SizedBox(width: 6),
                FutureBuilder<String>(
                  future: _getFirstCustomerName(flight.customerIds),
                  builder: (context, snapshot) => Text(
                    snapshot.data ?? 'Customer',
                    style: const TextStyle(
                        fontSize: 13,
                        color: _textMid,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            if (flight.notes != null && flight.notes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes_rounded,
                      size: 14, color: _textGrey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      flight.notes!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: _textGrey,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            // ── Action buttons ───────────────────────────────
            if (isReady) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _startFlight(flight),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accent,
                        side: const BorderSide(color: _accent),
                        padding:
                            const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Start Flight',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _markFlightDone(flight),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding:
                            const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Done',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ] else if (isCompleted) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _greenBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline_rounded,
                        color: _green, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Flight Completed',
                      style: TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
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

  // ── Empty state ───────────────────────────────────────────
  Widget _buildEmpty({required bool isCompleted}) {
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
            child: Icon(
              isCompleted
                  ? Icons.check_circle_outline_rounded
                  : Icons.flight_takeoff_rounded,
              color: _accent,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isCompleted ? 'No completed flights' : 'No upcoming flights',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _textDark),
          ),
          const SizedBox(height: 6),
          Text(
            isCompleted
                ? 'Completed flights will appear here'
                : 'You have no flights scheduled',
            style: const TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }

  // ── Error state ───────────────────────────────────────────
  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: Color(0xFFD32F2F), size: 34),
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

  // ── Action methods ─────────────────────────────────────────
  Future<void> _startFlight(FlightEventModel flight) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(children: [
          Icon(Icons.flight_takeoff_rounded,
              color: Color(0xFF4CAF50), size: 16),
          SizedBox(width: 8),
          Text('Flight started'),
        ]),
        backgroundColor: const Color(0xFF1A1A2E),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _markFlightDone(FlightEventModel flight) async {
    try {
      await FirebaseFirestore.instance
          .collection('flight_events')
          .doc(flight.id)
          .update({
        'status': FlightStatus.waitingEquipmentCheck.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PilotEquipmentUpdateScreen(
              flightId: flight.id,
              assignedEquipmentIds: flight.assignedEquipmentIds,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.error_outline_rounded,
                  color: Color(0xFFEF5350), size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text('Error: $e')),
            ]),
            backgroundColor: const Color(0xFF1A1A2E),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<String> _getFirstCustomerName(List<String> customerIds) async {
    if (customerIds.isEmpty) return 'No customers';
    try {
      final customer =
          await customerService.getCustomerById(customerIds[0]);
      return customer?.name ?? 'Customer';
    } catch (_) {
      return 'Customer';
    }
  }
}

// ── Status config data class ───────────────────────────────────
class _StatusCfg {
  final String label;
  final Color color;
  final Color bg;
  final IconData icon;
  const _StatusCfg(
      {required this.label,
      required this.color,
      required this.bg,
      required this.icon});
}