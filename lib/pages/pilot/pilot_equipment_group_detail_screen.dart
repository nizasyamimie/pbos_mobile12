import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../model/equipment_model.dart';
import '../../services/equipment_service.dart';

class PilotEquipmentGroupDetailScreen extends StatefulWidget {
  final String groupName;
  final List<String> equipmentIds;

  const PilotEquipmentGroupDetailScreen({
    super.key,
    required this.groupName,
    required this.equipmentIds,
  });

  @override
  State<PilotEquipmentGroupDetailScreen> createState() =>
      _PilotEquipmentGroupDetailScreenState();
}

class _PilotEquipmentGroupDetailScreenState
    extends State<PilotEquipmentGroupDetailScreen> {
  final EquipmentService _equipmentService = EquipmentService();

  List<EquipmentModel> _equipmentList = [];
  Map<String, String> _updatedStatuses = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    try {
      setState(() => _isLoading = true);

      List<EquipmentModel> equipmentList = [];

      for (final equipmentId in widget.equipmentIds) {
        final equipment = await _equipmentService.getEquipmentById(equipmentId);
        if (equipment != null) {
          equipmentList.add(equipment);
          _updatedStatuses[equipment.id] = equipment.status;
        }
      }

      if (mounted) {
        setState(() {
          _equipmentList = equipmentList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading equipment: $e')),
        );
      }
    }
  }

  void _showStatusDialog(EquipmentModel equipment) {
    String selectedStatus = _updatedStatuses[equipment.id] ?? equipment.status;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Update ${equipment.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Equipment Status:'),
            const SizedBox(height: 16),
            DropdownButton<String>(
              value: selectedStatus,
              isExpanded: true,
              items: const ['good', 'damaged']
                  .map((status) => DropdownMenuItem(
                        value: status,
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: status == 'good' ? Colors.green : Colors.red,
                          ),
                        ),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  selectedStatus = value;
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                // Update equipment status in Firestore
                await FirebaseFirestore.instance
                    .collection('equipment')
                    .doc(equipment.id)
                    .update({
                  'status': selectedStatus,
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (mounted) {
                  setState(() {
                    _updatedStatuses[equipment.id] = selectedStatus;
                  });
                  Navigator.pop(context);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('${equipment.name} updated to $selectedStatus'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: selectedStatus == 'good' ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _equipmentList.isEmpty
              ? const Center(
                  child: Text(
                    'No equipment in this group',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _equipmentList.length,
                  itemBuilder: (context, index) {
                    final equipment = _equipmentList[index];
                    final currentStatus =
                        _updatedStatuses[equipment.id] ?? equipment.status;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        title: Text(
                          equipment.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (equipment.type.isNotEmpty)
                                Text(
                                  'Type: ${equipment.type}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Text('Status: '),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: currentStatus == 'good'
                                          ? Colors.green.withOpacity(0.15)
                                          : Colors.red.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      currentStatus.toUpperCase(),
                                      style: TextStyle(
                                        color: currentStatus == 'good'
                                            ? Colors.green
                                            : Colors.red,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _showStatusDialog(equipment),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
