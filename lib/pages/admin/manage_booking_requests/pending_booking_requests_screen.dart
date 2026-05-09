import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../model/booking_action_model.dart';
import '../../../services/booking_action_service.dart';

class PendingBookingRequestsScreen extends StatefulWidget {
  const PendingBookingRequestsScreen({super.key});

  @override
  State<PendingBookingRequestsScreen> createState() => _PendingBookingRequestsScreenState();
}

class _PendingBookingRequestsScreenState extends State<PendingBookingRequestsScreen> {
  final BookingActionService _bookingActionService = BookingActionService();
  bool _isProcessing = false;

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
                  : 'Cancellation request approved.',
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
                  : 'Cancellation request rejected.',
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
    final originalDate = action.originalFlightDate.toDate();
    final requestedTime = action.rescheduleData?.requestedTimeSlot;
    final reason = action.rescheduleData?.rescheduleReason ?? action.cancellationData?.cancellationReason;
    final refundInfo = action.cancellationData?.refundCalculated;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  action.actionType == BookingActionType.reschedule
                      ? 'Reschedule Request'
                      : 'Cancellation Request',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Chip(
                  label: Text(action.status.name.replaceAll('pendingAdminReview', 'Pending Approval')),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Booking: ${action.bookingId}'),
            const SizedBox(height: 4),
            Text('Flight event: ${action.flightEventId}'),
            const SizedBox(height: 4),
            Text('Customer: ${action.customerId}'),
            const SizedBox(height: 8),
            Text('Original slot: ${_formatDate(originalDate)} ${_formatTimeFromSlot(requestedTime)}'),
            if (action.actionType == BookingActionType.reschedule) ...[
              const SizedBox(height: 8),
              Text('Request detail: ${reason ?? 'No reason provided'}'),
            ],
            if (action.actionType == BookingActionType.cancel && refundInfo != null) ...[
              const SizedBox(height: 8),
              Text('Refund estimate: RM${refundInfo.estimatedRefundAmount.toStringAsFixed(2)}'),
              Text('Refund rule: ${refundInfo.refundReason}'),
            ],
            if (reason != null && reason.isNotEmpty && action.actionType == BookingActionType.cancel) ...[
              const SizedBox(height: 8),
              Text('Cancel reason: $reason'),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isProcessing ? null : () => _rejectAction(action),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : () => _approveAction(action),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Change Requests'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<BookingAction>>(
        stream: _bookingActionService.streamPendingActions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error loading requests: ${snapshot.error}'));
          }

          final requests = snapshot.data ?? [];
          if (requests.isEmpty) {
            return const Center(
              child: Text('No pending booking requests.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              return _buildActionCard(requests[index]);
            },
          );
        },
      ),
    );
  }
}
