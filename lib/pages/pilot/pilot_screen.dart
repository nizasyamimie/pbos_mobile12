import 'package:flutter/material.dart';
import 'pilotflightscreen.dart';
import '../../services/auth_service.dart';

class PilotFlightsScreen extends StatefulWidget {
  const PilotFlightsScreen({Key? key}) : super(key: key);

  @override
  State<PilotFlightsScreen> createState() => _PilotFlightsScreenState();
}

class _PilotFlightsScreenState extends State<PilotFlightsScreen> {
  final authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return const PilotFlights();
  }
}
