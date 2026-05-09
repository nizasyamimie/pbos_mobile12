import 'package:flutter/material.dart';
import 'card_pending_screen.dart';
import 'slot_management_screen.dart';

class CalendarAndPendingScreen extends StatefulWidget {
  const CalendarAndPendingScreen({Key? key}) : super(key: key);

  @override
  State<CalendarAndPendingScreen> createState() => _CalendarAndPendingScreenState();
}

class _CalendarAndPendingScreenState extends State<CalendarAndPendingScreen>
    with TickerProviderStateMixin {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        toolbarHeight: 40,
        title: const Text(
          'Booking Management',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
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
            Tab(text: 'Calendar'),
            Tab(text: 'Pending'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          Padding(
            padding: EdgeInsets.zero,
            child: AdminSlotManagementScreen(),
          ),
          Padding(
            padding: EdgeInsets.zero,
            child: ManagePendingBookingsScreen(),
          ),
        ],
      ),
    );
  }
}