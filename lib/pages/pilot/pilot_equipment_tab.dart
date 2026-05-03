import 'package:flutter/material.dart';
import '../../model/equipment_group_model.dart';
import '../../services/equipment_group_service.dart';
import 'pilot_equipment_group_detail_screen.dart';

class PilotEquipmentTab extends StatefulWidget {
  const PilotEquipmentTab({Key? key}) : super(key: key);

  @override
  State<PilotEquipmentTab> createState() => _PilotEquipmentTabState();
}

class _PilotEquipmentTabState extends State<PilotEquipmentTab> {
  final EquipmentGroupService _equipmentGroupService = EquipmentGroupService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.blue.shade700,
            padding: const EdgeInsets.fromLTRB(16, 50, 16, 0), 
            child: const Text(
              'Equipment Group',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<EquipmentGroupModel>>(
              stream: _equipmentGroupService.getAllGroups(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final equipmentGroups = snapshot.data ?? [];

                if (equipmentGroups.isEmpty) {
                  return const Center(
                    child: Text(
                      'No equipment groups available',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: equipmentGroups.length,
                  itemBuilder: (context, index) {
                    final group = equipmentGroups[index];
                    return _buildGroupCard(group);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(EquipmentGroupModel group) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 2,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PilotEquipmentGroupDetailScreen(
              groupName: group.groupName,
              equipmentIds: group.equipmentIds,
            ),
          ),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.groupName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${group.equipmentIds.length} item${group.equipmentIds.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[400],
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
} 