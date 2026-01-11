import 'package:flutter/material.dart';
import '../../../services/pilot_service.dart';
import '../../../home/models/pilot_model.dart';
import 'pilot_detail_screen.dart';
import 'add_pilot_screen.dart';

class ManagePilotsScreen extends StatelessWidget {
  const ManagePilotsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final pilotService = PilotService();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddPilotScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<PilotModel>>(
        stream: pilotService.getAllPilots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final pilots = snapshot.data ?? [];

          if (pilots.isEmpty) {
            return const Center(child: Text('No pilots found'));
          }

          return ListView.builder(
            itemCount: pilots.length,
            itemBuilder: (context, index) {
              final pilot = pilots[index];
              return ListTile(
                leading: CircleAvatar(
                  child: Text(pilot.name[0].toUpperCase()),
                ),
                title: Text(pilot.name),
                subtitle: Text(pilot.email),
                trailing: pilot.isActive
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : const Icon(Icons.cancel, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PilotDetailScreen(pilotId: pilot.id),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
