import 'package:flutter/material.dart';
import '../../../services/pilot_service.dart';
import '../../../home/models/pilot_model.dart';

class PilotDetailScreen extends StatefulWidget {
  final String pilotId;

  const PilotDetailScreen({Key? key, required this.pilotId}) : super(key: key);

  @override
  State<PilotDetailScreen> createState() => _PilotDetailScreenState();
}

class _PilotDetailScreenState extends State<PilotDetailScreen> {
  final PilotService _pilotService = PilotService();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseController = TextEditingController();
  final _experienceController = TextEditingController();
  bool _isLoading = true;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _loadPilot();
  }

  Future<void> _loadPilot() async {
    setState(() => _isLoading = true);
    try {
      final pilot = await _pilotService.getPilotById(widget.pilotId);
      if (pilot != null && mounted) {
        _nameController.text = pilot.name;
        _emailController.text = pilot.email;
        _phoneController.text = pilot.phone;
        _licenseController.text = pilot.licenseNumber ?? '';
        _experienceController.text = pilot.experienceYears?.toString() ?? '';
        setState(() => _isActive = pilot.isActive);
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

  Future<void> _updatePilot() async {
    try {
      await _pilotService.updatePilot(
        pilotId: widget.pilotId,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        licenseNumber: _licenseController.text.trim().isEmpty
            ? null
            : _licenseController.text.trim(),
        experienceYears: _experienceController.text.trim().isEmpty
            ? null
            : int.tryParse(_experienceController.text.trim()),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilot updated successfully')),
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
        await _pilotService.retirePilot(widget.pilotId);
      } else {
        await _pilotService.reactivatePilot(widget.pilotId);
      }
      setState(() => _isActive = !_isActive);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pilot ${_isActive ? 'retired' : 'reactivated'}')),
      );
      _loadPilot();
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
        title: const Text('Pilot Details'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _licenseController,
              decoration: const InputDecoration(labelText: 'License Number'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _experienceController,
              decoration: const InputDecoration(labelText: 'Experience (Years)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _updatePilot,
              child: const Text('Update Pilot'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _toggleRetire,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isActive ? Colors.orange : Colors.green,
              ),
              child: Text(_isActive ? 'Retire Pilot' : 'Reactivate Pilot'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _licenseController.dispose();
    _experienceController.dispose();
    super.dispose();
  }
}
