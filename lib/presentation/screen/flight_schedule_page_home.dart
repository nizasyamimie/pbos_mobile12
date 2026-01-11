// lib/pages/flight_schedule_page.dart
import 'package:flutter/material.dart';
import '../../home/widgets/bottom_nav_bar.dart';

class FlightSchedulePage extends StatelessWidget {
  const FlightSchedulePage({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paragliding Schedule'),
        backgroundColor: Colors.blue[900],
      ),
      body: const Center(
        child: Text(
          'Paragliding Schedule Page\n(Coming Soon)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        selectedIndex: 1,
        onItemTapped: (index) {
          if (index == 0) {
            Navigator.pop(context);
          }
        },
      ),
    );
  }
}