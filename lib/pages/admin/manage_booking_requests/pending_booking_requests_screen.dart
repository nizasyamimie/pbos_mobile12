import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../model/booking_action_model.dart';
import '../../../services/booking_action_service.dart';

class PendingBookingRequestsScreen extends StatefulWidget {
  const PendingBookingRequestsScreen({super.key});

  @override
  State<PendingBookingRequestsScreen> createState() => _PendingBookingRequestsScreenState();
}

class _PendingBookingRequestsScreenState extends State<PendingBookingRequestsScreen>
    with SingleTickerProviderStateMixin {
  final BookingActionService _bookingActionService = BookingActionService();
  bool _isProcessing = false;
  late TabController _tabController;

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

  Future<void> _approveAction(BookingAction action) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      if (action.actionType == BookingActionType.reschedule) {
        await _bookingActionService.adminApproveReschedule(
          actionId: action.id,
          adminId: currentUser.uid,
        );
      } else {
        final approvedAmount = action.cancellationData?.refundCalculated.estimatedRefundAmount ?? 0;
        await _bookingActionService.adminApproveCancellation(
          actionId: action.id,
          adminId: currentUser.uid,
          approvedRefundAmount: approvedAmount,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action.actionType == BookingActionType.reschedule
                  ? 'Reschedule request approved.'
                  : 'Refund issued.',
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to approve request: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _rejectAction(BookingAction action) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Reject Request'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Rejection Reason',
              hintText: 'Enter why this request is rejected',
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );

    if (reason == null || reason.isEmpty) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      if (action.actionType == BookingActionType.reschedule) {
        await _bookingActionService.adminRejectReschedule(
          actionId: action.id,
          adminId: currentUser.uid,
          rejectionReason: reason,
        );
      } else {
        await _bookingActionService.adminRejectCancellation(
          actionId: action.id,
          adminId: currentUser.uid,
          rejectionReason: reason,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action.actionType == BookingActionType.reschedule
                  ? 'Reschedule request rejected.'
                  : 'Refund issued.',
            ),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reject request: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Widget _buildActionCard(BookingAction action) {
  final isReschedule = action.actionType == BookingActionType.reschedule;
  final originalDate = action.originalFlightDate.toDate();
  final requestedTime = action.rescheduleData?.requestedTimeSlot;
  final reason = action.rescheduleData?.rescheduleReason ??
      action.cancellationData?.cancellationReason;
  final bankAccountDetails = action.cancellationData?.bankAccountDetails;
  final refundInfo = action.cancellationData?.refundCalculated;

  final typeColor = isReschedule ? Colors.blue.shade700 : Colors.orange.shade700;
  final typeBgColor = isReschedule ? Colors.blue.shade50 : Colors.orange.shade50;
  final typeLabel = isReschedule ? 'Reschedule Request' : 'Cancellation Request';
  final typeIcon = isReschedule ? Icons.schedule_rounded : Icons.cancel_outlined;

  return Container(
    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.07),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Type Banner ──────────────────────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: typeBgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(
            children: [
              Icon(typeIcon, size: 18, color: typeColor),
              const SizedBox(width: 8),
              Text(
                typeLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: typeColor,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber.shade400, width: 0.8),
                ),
                child: Text(
                  'Pending',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.amber.shade800,
                  ),
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Customer Row ─────────────────────────────────────────
              FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('bookings')
                    .doc(action.bookingId)
                    .get(),
                builder: (context, snapshot) {
                  final bookingData = snapshot.data?.exists == true
                      ? snapshot.data!.data() as Map<String, dynamic>
                      : null;
                  final name = bookingData?['name'] as String? ?? '—';
                  final phone = bookingData?['phone'] as String? ?? '—';
                  final initials = name != '—' && name.isNotEmpty
                      ? name.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase()
                      : '?';

                  return Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: typeColor.withOpacity(0.12),
                        child: Text(
                          initials,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: typeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            snapshot.connectionState == ConnectionState.waiting
                                ? _skeletonLine(140)
                                : Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                            const SizedBox(height: 3),
                            snapshot.connectionState == ConnectionState.waiting
                                ? _skeletonLine(100)
                                : Row(
                                    children: [
                                      Icon(Icons.phone_outlined,
                                          size: 13, color: Colors.grey.shade500),
                                      const SizedBox(width: 4),
                                      Text(
                                        phone,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 14),
              Divider(color: Colors.grey.shade100, height: 1),
              const SizedBox(height: 12),

              // ── Info Rows ─────────────────────────────────────────────
              _infoRow(
                Icons.calendar_today_rounded,
                'Slot Date',
                '${_formatDate(originalDate)}'
                '${requestedTime != null && requestedTime.isNotEmpty ? '  ($requestedTime)' : ''}',
              ),
              const SizedBox(height: 8),

              FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('flight_events')
                    .doc(action.flightEventId)
                    .get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _infoRowSkeleton(Icons.access_time_rounded, 'Slot Time');
                  }
                  final data = snapshot.data?.data() as Map<String, dynamic>?;
                  return _infoRow(
                    Icons.access_time_rounded,
                    'Slot Time',
                    data?['timeRange'] as String? ?? '—',
                  );
                },
              ),

              if (reason != null && reason.isNotEmpty) ...[
                const SizedBox(height: 8),
                _infoRow(
                  Icons.notes_rounded,
                  isReschedule ? 'Reason' : 'Cancel Reason',
                  reason,
                ),
              ],

              // ── Refund Block (cancellation only) ─────────────────────
              if (!isReschedule &&
                  bankAccountDetails != null &&
                  bankAccountDetails.isNotEmpty) ...[
                const SizedBox(height: 8),
                _infoRow(
                  Icons.account_balance_rounded,
                  'Bank Account',
                  bankAccountDetails,
                ),
              ],

              if (!isReschedule && refundInfo != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.shade200, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.payments_outlined,
                          size: 20, color: Colors.green.shade700),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimated Refund',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              refundInfo.refundReason,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'RM ${refundInfo.estimatedRefundAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: Colors.green.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // ── Action Buttons ────────────────────────────────────────
              if (isReschedule)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing ? null : () => _rejectAction(action),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Reject'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade600,
                          side: BorderSide(color: Colors.red.shade300),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : () => _approveAction(action),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing ? null : () => _approveAction(action),
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: const Text('Process Refund'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 4),
            ],
          ),
        ),
      ],
    ),
  );
}

// ── Helpers ────────────────────────────────────────────────────────────────

Widget _infoRow(IconData icon, String label, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 15, color: Colors.grey.shade500),
      const SizedBox(width: 8),
      Text(
        '$label:  ',
        style: TextStyle(
          fontSize: 13,
          color: Colors.grey.shade500,
          fontWeight: FontWeight.w500,
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

Widget _infoRowSkeleton(IconData icon, String label) {
  return Row(
    children: [
      Icon(icon, size: 15, color: Colors.grey.shade400),
      const SizedBox(width: 8),
      Text(
        '$label:  ',
        style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
      ),
      _skeletonLine(80),
    ],
  );
}

Widget _skeletonLine(double width) {
  return Container(
    width: width,
    height: 12,
    decoration: BoxDecoration(
      color: Colors.grey.shade200,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatTimeFromSlot(String? slot) {
    if (slot == null || slot.isEmpty) return '';
    return '($slot)';
  }

  @override
@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: const Color(0xFFF5F6FA),
    body: NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverAppBar(
          expandedHeight: 90,
          pinned: true,
          elevation: 0,
          backgroundColor: const Color(0xFF1A237E),
          iconTheme: const IconThemeData(color: Colors.white),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        ' Booking Change Requests',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                    ],
                  ),
                ),
              ),
            ),
            titlePadding: const EdgeInsets.only(left: 20, bottom: 48),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            indicatorWeight: 2.5,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            tabs: const [
              Tab(text: 'Reschedules'),
              Tab(text: 'Cancellations'),
            ],
          ),
        ),
      ],
      body: StreamBuilder<List<BookingAction>>(
        stream: _bookingActionService.streamPendingActions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF3D5AFE), strokeWidth: 2.5),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72, height: 72,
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
                          color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 6),
                  Text('${snapshot.error}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF9E9E9E)),
                      textAlign: TextAlign.center),
                ],
              ),
            );
          }

          final requests = snapshot.data ?? [];
          final reschedules = requests
              .where((a) => a.actionType == BookingActionType.reschedule)
              .toList();
          final cancellations = requests
              .where((a) => a.actionType == BookingActionType.cancel)
              .toList();

          return TabBarView(
            controller: _tabController,
            children: [
              reschedules.isEmpty
                  ? _buildEmpty('No pending reschedule requests')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: reschedules.length,
                      itemBuilder: (context, index) =>
                          _buildActionCard(reschedules[index]),
                    ),
              cancellations.isEmpty
                  ? _buildEmpty('No pending cancellation requests')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: cancellations.length,
                      itemBuilder: (context, index) =>
                          _buildActionCard(cancellations[index]),
                    ),
            ],
          );
        },
      ),
    ),
  );
}

Widget _buildEmpty(String message) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.inbox_rounded,
              color: Color(0xFF3D5AFE), size: 34),
        ),
        const SizedBox(height: 16),
        Text(message,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A2E))),
        const SizedBox(height: 6),
        const Text('Check back later',
            style: TextStyle(fontSize: 13, color: Color(0xFF9E9E9E))),
      ],
    ),
  );
 }
}
