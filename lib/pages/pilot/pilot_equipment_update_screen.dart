import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../model/equipment_model.dart';
import '../../model/equipment_group_model.dart';
import '../../model/flight_event_model.dart';
import '../../services/equipment_service.dart';
import '../../services/equipment_group_service.dart';

class PilotEquipmentUpdateScreen extends StatefulWidget {
  final String flightId;
  final List<String> assignedEquipmentIds;

  const PilotEquipmentUpdateScreen({
    super.key,
    required this.flightId,
    required this.assignedEquipmentIds,
  });

  @override
  State<PilotEquipmentUpdateScreen> createState() =>
      _PilotEquipmentUpdateScreenState();
}

class _PilotEquipmentUpdateScreenState
    extends State<PilotEquipmentUpdateScreen> {
  final EquipmentService _equipmentService = EquipmentService();
  final EquipmentGroupService _equipmentGroupService = EquipmentGroupService();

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

      // assignedEquipmentIds contains equipment GROUP IDs, not individual equipment IDs
      for (final groupId in widget.assignedEquipmentIds) {
        // Fetch the equipment group
        final groupDoc = await FirebaseFirestore.instance
            .collection('equipment_groups')
            .doc(groupId)
            .get();

        if (groupDoc.exists) {
          final group = EquipmentGroupModel.fromFirestore(groupDoc);

          // Get all individual equipment from this group
          for (final equipmentId in group.equipmentIds) {
            final equipment =
                await _equipmentService.getEquipmentById(equipmentId);
            if (equipment != null) {
              equipmentList.add(equipment);
              _updatedStatuses[equipment.id] = equipment.status;
            }
          }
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
            onPressed: () {
              setState(() {
                _updatedStatuses[equipment.id] = selectedStatus;
              });
              Navigator.pop(context);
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

  Future<void> _confirmEquipmentUpdate() async {
    if (_updatedStatuses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No equipment to update')),
      );
      return;
    }

    try {
      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Updating equipment and flight...'),
              ],
            ),
          ),
        );
      }

      // Update all equipment statuses
      for (final entry in _updatedStatuses.entries) {
        final equipmentId = entry.key;
        final newStatus = entry.value;

        await FirebaseFirestore.instance
            .collection('equipment')
            .doc(equipmentId)
            .update({
          'status': newStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Update flight status to "completed"
      await FirebaseFirestore.instance
          .collection('flight_events')
          .doc(widget.flightId)
          .update({
        'status': FlightStatus.completed.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        // Close loading dialog
        Navigator.pop(context);

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Equipment check completed and flight marked as done'),
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Navigate back to flight tab
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        // Close loading dialog
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipment Check'),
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
                    'No equipment assigned to this flight',
                    textAlign: TextAlign.center,
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _equipmentList.length,
                        itemBuilder: (context, index) {
                          final equipment = _equipmentList[index];
                          final currentStatus =
                              _updatedStatuses[equipment.id] ??
                                  equipment.status;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(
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
                                child: Row(
                                  children: [
                                    const Text('Status: '),
                                    Container(
                                      padding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                      decoration: BoxDecoration(
                                        color: currentStatus == 'good'
                                            ? Colors.green.withOpacity(0.15)
                                            : Colors.red.withOpacity(0.15),
                                        borderRadius:
                                            BorderRadius.circular(6),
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
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () =>
                                    _showStatusDialog(equipment),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _confirmEquipmentUpdate,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[700],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Confirm Equipment Update',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
