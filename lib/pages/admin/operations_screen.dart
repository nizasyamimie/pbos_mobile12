import 'package:flutter/material.dart';
import '../../services/weather_screen.dart';
import 'manage_booking_flight/manage_flight_events_screen.dart';
import 'manage_booking_flight/slot_management_screen.dart';
import 'manage_booking_flight/manage_pending_bookings_screen.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
        title: const Text('Operations'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          indicatorWeight: 4.0,
          labelPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          tabs: const [
            Tab(
              icon: Icon(Icons.calendar_today, size: 28),
              text: 'Calendar',
            ),
            Tab(
              icon: Icon(Icons.book_online, size: 28),
              text: 'Bookings',
            ),
            Tab(
              icon: Icon(Icons.flight, size: 28),
              text: 'Events',
            ),
            Tab(
              icon: Icon(Icons.cloud, size: 28),
              text: 'Weather',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          AdminSlotManagementScreen(),
          ManagePendingBookingsScreen(),
          ManageFlightEventsScreen(),
          WeatherScreen(),
        ],
      ),
    );
  }
}