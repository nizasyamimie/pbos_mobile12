import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/flight_event_service.dart';
import '../../../model/flight_event_model.dart';
import 'flight_event_detail_screen.dart';

class ManageFlightEventsScreen extends StatefulWidget {
  const ManageFlightEventsScreen({Key? key}) : super(key: key);

  @override
  State<ManageFlightEventsScreen> createState() =>
      _ManageFlightEventsScreenState();
}

class _ManageFlightEventsScreenState
    extends State<ManageFlightEventsScreen> {
  final FlightEventService _flightEventService = FlightEventService();
  FlightStatus? _filterStatus;

  static const List<FlightStatus> _manageStatuses = [
    FlightStatus.weatherCheck,
    FlightStatus.weatherUnsafe,
    FlightStatus.readyForAssignment,
    FlightStatus.readyForFlight,
    FlightStatus.reschedulePendingCustomer,
  ];

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _textMid   = Color(0xFF757575);
  static const _border    = Color(0xFFE8EAF6);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: StreamBuilder<List<FlightEventModel>>(
        stream: _flightEventService.getAllFlightEvents(),
        builder: (context, snapshot) {
          final allEvents = (snapshot.data ?? [])
              .where((e) => _manageStatuses.contains(e.status))
              .toList();

          final filtered = _filterStatus == null
              ? allEvents
              : allEvents
                  .where((e) => e.status == _filterStatus)
                  .toList();

          return CustomScrollView(
            slivers: [
              _buildAppBar(allEvents),
              SliverToBoxAdapter(child: _buildFilterBar()),
              if (snapshot.connectionState == ConnectionState.waiting)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                        color: _accent, strokeWidth: 2.5),
                  ),
                )
              else if (snapshot.hasError)
                SliverFillRemaining(
                    child: _buildError(snapshot.error.toString()))
              else if (filtered.isEmpty)
                SliverFillRemaining(child: _buildEmpty())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _FlightEventCard(
                        event: filtered[index],
                        onTap: () => Navigator.push(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (_, animation, __) =>
                                FlightEventDetailScreen(
                                    eventId: filtered[index].id),
                            transitionsBuilder:
                                (_, animation, __, child) =>
                                    SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutCubic)),
                              child: child,
                            ),
                            transitionDuration:
                                const Duration(milliseconds: 300),
                          ),
                        ),
                      ),
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ── App bar ───────────────────────────────────────────────
  Widget _buildAppBar(List<FlightEventModel> all) {
    final counts = <FlightStatus, int>{};
    for (final e in all) {
      counts[e.status] = (counts[e.status] ?? 0) + 1;
    }

    return SliverAppBar(
      expandedHeight: 90,
      pinned: true,
      elevation: 0,
      backgroundColor: _indigo,
      automaticallyImplyLeading: true,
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
                    '    Flight Events',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${all.length} active event${all.length == 1 ? '' : 's'}',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 20, bottom: 14),
      ),
    );
  }

  // ── Filter bar ────────────────────────────────────────────
  Widget _buildFilterBar() {
    final filters = <FlightStatus?>[null, ..._manageStatuses];

    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = filters[index];
          final selected = _filterStatus == status;
          final cfg = status != null ? _FlightEventCard._statusConfig(status) : null;

          return GestureDetector(
            onTap: () => setState(() => _filterStatus = status),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              decoration: BoxDecoration(
                color: selected
                    ? (cfg?.color ?? _accent)
                    : Colors.white,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: selected
                      ? (cfg?.color ?? _accent)
                      : _border,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: (cfg?.color ?? _accent)
                              .withOpacity(0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 4,
                        )
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cfg != null) ...[
                    Icon(cfg.icon,
                        size: 13,
                        color: selected ? Colors.white : _textMid),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    status == null
                        ? 'All'
                        : cfg!.shortLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: selected ? Colors.white : _textMid,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Empty / error ─────────────────────────────────────────
  Widget _buildEmpty() {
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
            child: const Icon(Icons.flight_rounded,
                color: _accent, size: 34),
          ),
          const SizedBox(height: 16),
          const Text('No flight events found',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 6),
          const Text('Try a different filter',
              style: TextStyle(fontSize: 13, color: _textGrey)),
        ],
      ),
    );
  }

  Widget _buildError(String error) {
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
          Text(error,
              style: const TextStyle(fontSize: 12, color: _textGrey),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Status config data class
// ──────────────────────────────────────────────────────────────
class _StatusConfig {
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatusConfig({
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.color,
    required this.bg,
  });
}

// ──────────────────────────────────────────────────────────────
// Flight event card
// ──────────────────────────────────────────────────────────────
class _FlightEventCard extends StatelessWidget {
  final FlightEventModel event;
  final VoidCallback onTap;

  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF9E9E9E);
  static const _border   = Color(0xFFE8EAF6);



  const _FlightEventCard({required this.event, required this.onTap});
  static _StatusConfig _statusConfig(FlightStatus status) {
    switch (status) {
      case FlightStatus.weatherCheck:
        return _StatusConfig(
          label: 'Weather Check',
          shortLabel: 'Weather Check',
          icon: Icons.cloud_rounded,
          color: const Color(0xFF00796B),
          bg: const Color(0xFFE0F2F1),
        );
      case FlightStatus.weatherUnsafe:
        return _StatusConfig(
          label: 'Weather Unsafe',
          shortLabel: 'Unsafe',
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFD84315),
          bg: const Color(0xFFFBE9E7),
        );
      case FlightStatus.readyForAssignment:
        return _StatusConfig(
          label: 'Ready for Assignment',
          shortLabel: 'Assignment',
          icon: Icons.assignment_ind_rounded,
          color: const Color(0xFF3D5AFE),
          bg: const Color(0xFFEEF2FF),
        );
      case FlightStatus.readyForFlight:
        return _StatusConfig(
          label: 'Ready for Flight',
          shortLabel: 'Ready',
          icon: Icons.flight_takeoff_rounded,
          color: const Color(0xFF2E7D32),
          bg: const Color(0xFFE8F5E9),
        );
      case FlightStatus.reschedulePendingCustomer:
        return _StatusConfig(
          label: 'Pending Customer Response',
          shortLabel: 'Pending',
          icon: Icons.hourglass_top_rounded,
          color: const Color(0xFFE65100),
          bg: const Color(0xFFFFF3E0),
        );
      default:
        return _StatusConfig(
          label: status.name,
          shortLabel: status.name,
          icon: Icons.info_outline_rounded,
          color: _textGrey,
          bg: const Color(0xFFF5F5F5),
        );
    }
  }
  @override
  Widget build(BuildContext context) {
    final cfg = _statusConfig(event.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top row: date + status badge ─────────────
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
                            DateFormat('dd').format(event.scheduledDate),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: cfg.color,
                              height: 1,
                            ),
                          ),
                          Text(
                            DateFormat('MMM').format(event.scheduledDate)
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
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('EEEE, d MMMM yyyy')
                                .format(event.scheduledDate),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _textDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded,
                                  size: 12, color: _textGrey),
                              const SizedBox(width: 4),
                              Text(event.timeRange,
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
                        border: Border.all(
                            color: cfg.color.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(cfg.icon, size: 12, color: cfg.color),
                          const SizedBox(width: 4),
                          Text(
                            cfg.shortLabel,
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

                // ── Divider ───────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Container(height: 1, color: _border),
                ),

                // ── Bottom row: customers + assignments ───────
                Row(
                  children: [
                    _InfoChip(
                      icon: Icons.people_outline_rounded,
                      label:
                          '${event.customerIds.length} customer${event.customerIds.length == 1 ? '' : 's'}',
                    ),
                    if (event.hasPilot) ...[
                      const SizedBox(width: 10),
                      _InfoChip(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Pilot',
                        positive: true,
                      ),
                    ],
                    if (event.hasEquipment) ...[
                      const SizedBox(width: 10),
                      _InfoChip(
                        icon: Icons.check_circle_outline_rounded,
                        label:
                            '${event.assignedEquipmentIds.length} equip.',
                        positive: true,
                      ),
                    ],
                    const Spacer(),
                    const Icon(Icons.chevron_right_rounded,
                        color: Color(0xFFBDBDBD), size: 18),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Small info chip used inside cards
// ──────────────────────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool positive;

  static const _textGrey = Color(0xFF9E9E9E);

  const _InfoChip({
    required this.icon,
    required this.label,
    this.positive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        positive ? const Color(0xFF2E7D32) : _textGrey;
    final bg = positive
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFF5F5F5);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}