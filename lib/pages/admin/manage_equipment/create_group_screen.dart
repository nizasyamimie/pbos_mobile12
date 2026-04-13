import 'package:flutter/material.dart';
import '../../../model/equipment_model.dart';
import '../../../services/equipment_group_service.dart';
import '../../../services/equipment_service.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({Key? key}) : super(key: key);

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _groupNameController = TextEditingController();
  final _groupService = EquipmentGroupService();
  final _equipmentService = EquipmentService();
  final Set<String> _selectedEquipmentIds = {};
  bool _isSaving = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  Future<void> _saveGroup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await _groupService.createGroup(
        groupName: _groupNameController.text.trim(),
        equipmentIds: _selectedEquipmentIds.toList(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipment group created')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Equipment Group'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _groupNameController,
                decoration: const InputDecoration(labelText: 'Group Name *'),
                validator: (value) => value?.trim().isEmpty ?? true ? 'Group name is required' : null,
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Select equipment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<EquipmentModel>>(
                stream: _equipmentService.getAllEquipment(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final equipmentList = snapshot.data ?? [];

                  if (equipmentList.isEmpty) {
                    return const Center(child: Text('No equipment available for grouping'));
                  }

                  return ListView.builder(
                    itemCount: equipmentList.length,
                    itemBuilder: (context, index) {
                      final equipment = equipmentList[index];
                      final selected = _selectedEquipmentIds.contains(equipment.id);
                      return CheckboxListTile(
                        value: selected,
                        title: Text(equipment.name),
                        subtitle: Text('${equipment.type} • ${equipment.status}'),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedEquipmentIds.add(equipment.id);
                            } else {
                              _selectedEquipmentIds.remove(equipment.id);
                            }
                          });
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveGroup,
              child: _isSaving ? const CircularProgressIndicator() : const Text('Save Group'),
            ),
          ],
        ),
      ),
    );
  }
}
