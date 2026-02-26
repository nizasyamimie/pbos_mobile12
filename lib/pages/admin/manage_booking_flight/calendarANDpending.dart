import 'package:flutter/material.dart'; 
import 'manage_pending_bookings_screen.dart';
import 'slot_management_screen.dart'; 

class CalendarAndPendingScreen extends StatefulWidget {
  const CalendarAndPendingScreen({Key? key}) : super(key: key);

  @override
  State<CalendarAndPendingScreen> createState() => _CalendarAndPendingScreenState();
} 

class _CalendarAndPendingScreenState extends State<CalendarAndPendingScreen> with TickerProviderStateMixin {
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
      appBar: AppBar(
        title: const Text('Booking Management'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white, 
      ),
        body: Column(
          children: [
            TabBar(
              controller: _tabController,
              indicatorColor: Colors.blue.shade700,
              labelColor: Colors.blue.shade700,
              unselectedLabelColor: Colors.grey,
              isScrollable: false,
              indicatorWeight: 2.0,
              labelPadding: const EdgeInsets.symmetric(horizontal: 16.0),
              tabs: const [
                Tab(
                  text: 'Calendar',
                ),
                Tab(
                  text: 'Pending Bookings',
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  AdminSlotManagementScreen(),
                  ManagePendingBookingsScreen(),
                ],
              ),
            ),
          ],
        ),
    );
  }
} 
