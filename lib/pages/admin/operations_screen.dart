import 'package:flutter/material.dart';
import 'manage_booking_flight/calendarANDpending.dart';
import 'manage_cflightEvent/manage_flight_events_screen.dart';
import '../../services/weather_screen.dart';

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
    _tabController = TabController(length: 3, vsync: this);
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
          isScrollable: false,  
          indicatorWeight: 2.0,
          labelPadding: const EdgeInsets.symmetric(horizontal: 8.0),
          tabs: const [
            Tab(
              icon: Icon(Icons.book_online, size: 20),
              text: 'Bookings',
            ),
            Tab(
              icon: Icon(Icons.flight, size: 20),
              text: 'Events',
            ),
            Tab(
              icon: Icon(Icons.cloud, size: 20),
              text: 'Weather',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          CalendarAndPendingScreen(),
          ManageFlightEventsScreen(),
          WeatherScreen(),
        ],
      ),
    );
  }
}