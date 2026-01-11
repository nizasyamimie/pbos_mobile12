import 'package:flutter/material.dart';
import '../../../services/equipment_service.dart';
import '../../../home/models/equipment_model.dart';
import 'equipment_detail_screen.dart';
import 'add_equipment_screen.dart';

class ManageEquipmentScreen extends StatelessWidget {
  const ManageEquipmentScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final equipmentService = EquipmentService();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddEquipmentScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<EquipmentModel>>(
        stream: equipmentService.getAllEquipment(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final equipmentList = snapshot.data ?? [];

          if (equipmentList.isEmpty) {
            return const Center(child: Text('No equipment found'));
          }

          return ListView.builder(
            itemCount: equipmentList.length,
            itemBuilder: (context, index) {
              final equipment = equipmentList[index];
              return ListTile(
                leading: const Icon(Icons.settings),
                title: Text(equipment.name),
                subtitle: Text('${equipment.type} - ${equipment.barcode}'),
                trailing: equipment.isActive
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : const Icon(Icons.cancel, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EquipmentDetailScreen(
                        equipmentId: equipment.id,
                      ),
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
