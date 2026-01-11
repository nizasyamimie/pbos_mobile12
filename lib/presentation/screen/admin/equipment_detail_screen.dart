import 'package:flutter/material.dart';
import '../../../services/equipment_service.dart';
import '../../../home/models/equipment_model.dart';

class EquipmentDetailScreen extends StatefulWidget {
  final String equipmentId;

  const EquipmentDetailScreen({Key? key, required this.equipmentId}) : super(key: key);

  @override
  State<EquipmentDetailScreen> createState() => _EquipmentDetailScreenState();
}

class _EquipmentDetailScreenState extends State<EquipmentDetailScreen> {
  final EquipmentService _equipmentService = EquipmentService();
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _serialController = TextEditingController();
  bool _isLoading = true;
  bool _isActive = true;
  String _barcode = '';

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    setState(() => _isLoading = true);
    try {
      final equipment = await _equipmentService.getEquipmentById(widget.equipmentId);
      if (equipment != null && mounted) {
        _nameController.text = equipment.name;
        _typeController.text = equipment.type;
        _descriptionController.text = equipment.description ?? '';
        _serialController.text = equipment.serialNumber ?? '';
        setState(() {
          _isActive = equipment.isActive;
          _barcode = equipment.barcode;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateEquipment() async {
    try {
      await _equipmentService.updateEquipment(
        equipmentId: widget.equipmentId,
        name: _nameController.text.trim(),
        type: _typeController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        serialNumber: _serialController.text.trim().isEmpty
            ? null
            : _serialController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipment updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _toggleRetire() async {
    try {
      if (_isActive) {
        await _equipmentService.retireEquipment(widget.equipmentId);
      } else {
        await _equipmentService.reactivateEquipment(widget.equipmentId);
      }
      setState(() => _isActive = !_isActive);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Equipment ${_isActive ? 'retired' : 'reactivated'}')),
      );
      _loadEquipment();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipment Details'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Barcode', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(_barcode, style: const TextStyle(fontSize: 18)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name *'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _typeController,
              decoration: const InputDecoration(labelText: 'Type *'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _serialController,
              decoration: const InputDecoration(labelText: 'Serial Number'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _updateEquipment,
              child: const Text('Update Equipment'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _toggleRetire,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isActive ? Colors.orange : Colors.green,
              ),
              child: Text(_isActive ? 'Retire Equipment' : 'Reactivate Equipment'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _descriptionController.dispose();
    _serialController.dispose();
    super.dispose();
  }
}
