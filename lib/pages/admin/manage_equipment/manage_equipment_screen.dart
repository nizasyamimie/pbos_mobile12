import 'package:flutter/material.dart';
import '../../../model/equipment_group_model.dart';
import '../../../model/equipment_model.dart';
import '../../../services/equipment_group_service.dart';
import '../../../services/equipment_service.dart';
import 'add_equipment_screen.dart';
import 'create_group_screen.dart';
import 'equipment_detail_screen.dart';

class EquipmentScreen extends StatefulWidget {
  const EquipmentScreen({Key? key}) : super(key: key);

  @override
  State<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EquipmentScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
        toolbarHeight: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'All Equipment'),
            Tab(text: 'Equipment Groups'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          AllEquipmentTab(),
          EquipmentGroupsTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddEquipmentScreen(),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CreateGroupScreen(),
              ),
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AllEquipmentTab extends StatelessWidget {
  const AllEquipmentTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final equipmentService = EquipmentService();

    return StreamBuilder<List<EquipmentModel>>(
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
              title: Text(equipment.name),
              subtitle: Text(
                '${equipment.type} • ${equipment.status}${equipment.serialNumber != null ? ' • ${equipment.serialNumber}' : ''}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EquipmentDetailScreen(
                          equipmentId: equipment.id,
                        ),
                      ),
                    );
                  } else if (value == 'delete') {
                    final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete Equipment'),
                            content: const Text('Are you sure you want to delete this equipment item?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ) ??
                        false;

                    if (confirmed) {
                      await equipmentService.deleteEquipment(equipment.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Equipment deleted')),
                        );
                      }
                    }
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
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
    );
  }
}

class EquipmentGroupsTab extends StatelessWidget {
  const EquipmentGroupsTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final groupService = EquipmentGroupService();

    return StreamBuilder<List<EquipmentGroupModel>>(
      stream: groupService.getAllGroups(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final groups = snapshot.data ?? [];

        if (groups.isEmpty) {
          return const Center(child: Text('No equipment groups found'));
        }

        return ListView.builder(
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final group = groups[index];
            return ListTile(
              leading: const Icon(Icons.group_work),
              title: Text(group.groupName),
              subtitle: Text('${group.equipmentIds.length} equipment item(s)'),
            );
          },
        );
      },
    );
  }
}
