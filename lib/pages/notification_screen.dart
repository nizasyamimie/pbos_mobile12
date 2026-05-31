import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../model/notification_model.dart';
import '../../services/notification_service.dart';

// ─────────────────────────────────────────────────────────────
//  NotificationsScreen
//
//  Works for both customer and admin — it uses the current
//  user's UID to load their own notifications.
//
//  How to reach this screen:
//    • Automatically via NotificationBadgeIcon (recommended)
//    • Or manually: Navigator.push(context,
//        MaterialPageRoute(builder: (_) => const NotificationsScreen()))
// ─────────────────────────────────────────────────────────────

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _svc = NotificationService();

  // ── Design tokens (matching FlightsScreen palette) ─────────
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

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    if (_uid == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          // ── App bar ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 80,
            pinned: true,
            elevation: 0,
            backgroundColor: _indigo,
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
                      children: const [
                        Text(
                          'Notifications',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Notification list ────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            sliver: StreamBuilder<List<NotificationModel>>(
              stream: _svc.getUserNotifications(_uid!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: _buildError(snapshot.error.toString()),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final notifications = snapshot.data ?? [];

                if (notifications.isEmpty) {
                  return SliverToBoxAdapter(child: _buildEmpty());
                }

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final n = notifications[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _NotificationTile(
                          notification: n,
                          onMarkRead: () => _svc.markAsRead(n.id),
                        ),
                      );
                    },
                    childCount: notifications.length,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.notifications_none_rounded,
                color: _accent, size: 34),
          ),
          const SizedBox(height: 16),
          const Text(
            'No notifications yet',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: _textDark),
          ),
          const SizedBox(height: 6),
          const Text(
            "You're all caught up!",
            style: TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: _red, size: 34),
          ),
          const SizedBox(height: 16),
          const Text(
            'Notification error',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: _textDark),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Individual notification tile
// ─────────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onMarkRead;

  static const _indigo   = Color(0xFF1A237E);
  static const _accent   = Color(0xFF3D5AFE);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF9E9E9E);
  static const _textMid  = Color(0xFF757575);
  static const _border   = Color(0xFFE8EAF6);
  static const _green    = Color(0xFF2E7D32);
  static const _greenBg  = Color(0xFFE8F5E9);
  static const _orange   = Color(0xFFE65100);
  static const _orangeBg = Color(0xFFFFF3E0);
  static const _red      = Color(0xFFD32F2F);
  static const _redBg    = Color(0xFFFFEBEE);

  const _NotificationTile({
    required this.notification,
    required this.onMarkRead,
  });

  // Pick icon + colour based on notification type
  ({IconData icon, Color iconColor, Color bgColor}) get _style {
    switch (notification.type) {
      case NotificationType.newBooking:
      case NotificationType.paymentResubmitted:
        return (
          icon: Icons.flight_takeoff_rounded,
          iconColor: _accent,
          bgColor: const Color(0xFFEEF2FF),
        );
      case NotificationType.bookingApproved:
        return (
          icon: Icons.check_circle_rounded,
          iconColor: _green,
          bgColor: _greenBg,
        );
      case NotificationType.bookingRejected:
        return (
          icon: Icons.error_rounded,
          iconColor: _red,
          bgColor: _redBg,
        );
      case NotificationType.bookingCancelled:
        return (
          icon: Icons.cancel_rounded,
          iconColor: _red,
          bgColor: _redBg,
        );
      default:
        return (
          icon: Icons.notifications_rounded,
          iconColor: _accent,
          bgColor: const Color(0xFFEEF2FF),
        );
    }
  }

  String _formatTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('dd MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final s = _style;
    final isUnread = !notification.isRead;

    return Container(
      decoration: BoxDecoration(
          color: isUnread
              ? const Color(0xFFEEF2FF).withOpacity(0.6)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUnread ? _accent.withOpacity(0.25) : _border,
            width: isUnread ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: s.bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(s.icon, color: s.iconColor, size: 20),
            ),
            const SizedBox(width: 12),

            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isUnread
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: _textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(notification.createdAt),
                        style: const TextStyle(
                            fontSize: 11, color: _textGrey),
                      ),
                      if (isUnread) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: onMarkRead,
                          icon: const Icon(
                            Icons.mark_email_read_rounded,
                            size: 20,
                            color: _accent,
                          ),
                          tooltip: 'Mark as read',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.message,
                    style: TextStyle(
                      fontSize: 13,
                      color: _textMid,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            // Unread dot
            if (isUnread) ...[
              const SizedBox(width: 8),
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 4),
                decoration: const BoxDecoration(
                  color: _accent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      );
  } 
}

