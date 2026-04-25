/*import 'package:flutter/material.dart';
import '../../model/equipment_model.dart';
import '../../services/equipment_service.dart';
import '../../services/flight_event_service.dart';

class PilotEquipmentScreen extends StatefulWidget {

  final String flightId;
  final List<String> assignedEquipmentIds;

  const PilotEquipmentScreen({
    super.key,
    required this.flightId,
    required this.assignedEquipmentIds,
  });

  @override
  State<PilotEquipmentScreen> createState() =>
      _PilotEquipmentScreenState();
}

class _PilotEquipmentScreenState
    extends State<PilotEquipmentScreen> {

  final EquipmentService _equipmentService =
      EquipmentService();

  final FlightEventService _flightEventService =
      FlightEventService();

  List<EquipmentModel> _equipmentList = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {

    final list =
        await _equipmentService
            .getEquipmentById(
                widget.assignedEquipmentId);

    setState(() {
      _equipmentList = [list];
      _isLoading = false;
    });
  }

  /// Update Condition Dialog
  void _showConditionDialog(
      EquipmentModel eq) {

    String selectedCondition =
        eq.status;

    showDialog(
      context: context,
      builder: (context) {

        return AlertDialog(
          title: Text("Update Condition"),

          content: DropdownButton<String>(
            value: selectedCondition,
            items: [
              "good",
              "damaged",
              "needs_maintenance"
            ]
                .map((c) =>
                    DropdownMenuItem(
                      value: c,
                      child: Text(c),
                    ))
                .toList(),

            onChanged: (value) {
              selectedCondition = value!;
            },
          ),

          actions: [

            TextButton(
              onPressed: () async {

                await _equipmentService
                    .updateCondition(
                  eq.id,
                  selectedCondition,
                );

                Navigator.pop(context);
                _loadEquipment();
              },
              child: Text("Save"),
            )

          ],
        );
      },
    );
  }

  /// Confirm Equipment Check
  Future<void> _confirmEquipment() async {

    /// Complete Flight
    await _flightEventService
        .completeFlight(widget.flightId);

    if (mounted) {

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content:
              Text("Flight Completed"),
        ),
      );

      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: Text("Equipment Check"),
      ),

      body: _isLoading
          ? Center(
              child:
                  CircularProgressIndicator())
          : Column(
              children: [

                Expanded(
                  child: ListView.builder(
                    itemCount:
                        _equipmentList.length,

                    itemBuilder:
                        (context, index) {

                      final eq =
                          _equipmentList[index];

                      return Card(
                        margin:
                            EdgeInsets.all(8),

                        child: ListTile(
                          title:
                              Text(eq.name),

                          subtitle: Text(
                              "Condition: ${eq.status}"),

                          trailing:
                              IconButton(
                            icon:
                                Icon(Icons.edit),

                            onPressed: () =>
                                _showConditionDialog(
                                    eq),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                /// Confirm Button
                Padding(
                  padding:
                      EdgeInsets.all(16),

                  child: SizedBox(
                    width:
                        double.infinity,

                    child: ElevatedButton(
                      onPressed:
                          _confirmEquipment,

                      child: Text(
                          "Confirm Equipment Check"),
                    ),
                  ),
                )

              ],
            ),
    );
  }
}*/