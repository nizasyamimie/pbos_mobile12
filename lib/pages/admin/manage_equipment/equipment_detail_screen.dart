import 'package:flutter/material.dart';
import '../../../services/equipment_service.dart';

class EquipmentDetailScreen extends StatefulWidget {
  final String equipmentId;

  const EquipmentDetailScreen({Key? key, required this.equipmentId})
      : super(key: key);

  @override
  State<EquipmentDetailScreen> createState() => _EquipmentDetailScreenState();
}

class _EquipmentDetailScreenState extends State<EquipmentDetailScreen> {
  final EquipmentService _equipmentService = EquipmentService();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _serialController = TextEditingController();
  bool _isLoading = true;
  String _selectedType = 'glider';
  String _selectedStatus = 'good';
  DateTime? _lastMaintenanceDate;

  static const equipmentTypes   = ['glider', 'harness', 'helmet', 'radio'];
  static const equipmentStatuses = ['good', 'damaged', 'retired'];

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _border    = Color(0xFFE8EAF6);

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    setState(() => _isLoading = true);
    try {
      final equipment =
          await _equipmentService.getEquipmentById(widget.equipmentId);
      if (equipment != null && mounted) {
        _nameController.text = equipment.name;
        _serialController.text = equipment.serialNumber ?? '';
        setState(() {
          _selectedType          = equipment.type;
          _selectedStatus        = equipment.status;
          _lastMaintenanceDate   = equipment.lastMaintenanceDate;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateEquipment() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await _equipmentService.updateEquipment(
        equipmentId:         widget.equipmentId,
        name:                _nameController.text.trim(),
        type:                _selectedType,
        status:              _selectedStatus,
        serialNumber:        _serialController.text.trim().isEmpty
            ? null
            : _serialController.text.trim(),
        lastMaintenanceDate: _lastMaintenanceDate,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipment updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteEquipment() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Text('Delete Equipment'),
            content: const Text(
                'Are you sure you want to delete this equipment item?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    try {
      await _equipmentService.deleteEquipment(widget.equipmentId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipment deleted')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _pickLastMaintenanceDate() async {
    final now      = DateTime.now();
    final selected = await showDatePicker(
      context:     context,
      initialDate: _lastMaintenanceDate ?? now,
      firstDate:   DateTime(2000),
      lastDate:    DateTime(now.year + 5),
    );
    if (selected != null) setState(() => _lastMaintenanceDate = selected);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
              color: _accent, strokeWidth: 2.5),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          // ── App bar ───────────────────────────────────────
          SliverAppBar(
            expandedHeight: 90,
            pinned: true,
            elevation: 0,
            backgroundColor: _indigo,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_indigo, _indigoMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Edit Equipment',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Update details or remove this item',
                          style: TextStyle(
                              color: Colors.white60, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              titlePadding:
                  const EdgeInsets.only(left: 20, bottom: 14),
            ),
          ),

          // ── Form body ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCard(children: [
                      _buildField(
                        controller: _nameController,
                        label: 'Name',
                        icon: Icons.label_outline_rounded,
                        validator: (v) =>
                            v?.trim().isEmpty ?? true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Type',
                        icon: Icons.category_outlined,
                        value: _selectedType,
                        items: equipmentTypes,
                        onChanged: (v) =>
                            setState(() => _selectedType = v!),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdown<String>(
                        label: 'Status',
                        icon: Icons.info_outline_rounded,
                        value: _selectedStatus,
                        items: equipmentStatuses,
                        onChanged: (v) =>
                            setState(() => _selectedStatus = v!),
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        controller: _serialController,
                        label: 'Serial Number (optional)',
                        icon: Icons.qr_code_rounded,
                      ),
                    ]),

                    const SizedBox(height: 12),

                    // Maintenance date
                    _buildCard(children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                                Icons.build_circle_outlined,
                                color: _accent,
                                size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text('Last Maintenance',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: _textGrey)),
                                const SizedBox(height: 2),
                                Text(
                                  _lastMaintenanceDate == null
                                      ? 'Not set'
                                      : _lastMaintenanceDate!
                                          .toLocal()
                                          .toString()
                                          .split(' ')[0],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: _textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _pickLastMaintenanceDate,
                            style: TextButton.styleFrom(
                                foregroundColor: _accent),
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ]),

                    const SizedBox(height: 24),

                    // Update button
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _updateEquipment,
                        icon: const Icon(Icons.save_rounded, size: 18),
                        label: const Text('Update Equipment',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Delete button
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _deleteEquipment,
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 18),
                        label: const Text('Delete Equipment',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(
                              color: Colors.red.shade200, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────

  Widget _buildCard({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: _textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: _textGrey),
        prefixIcon: Icon(icon, size: 18, color: _textGrey),
        filled: true,
        fillColor: _bg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required IconData icon,
    required T value,
    required List<T> items,
    required void Function(T?) onChanged,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14, color: _textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: _textGrey),
        prefixIcon: Icon(icon, size: 18, color: _textGrey),
        filled: true,
        fillColor: _bg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
      ),
      items: items
          .map((item) => DropdownMenuItem<T>(
                value: item,
                child: Text(item.toString()),
              ))
          .toList(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _serialController.dispose();
    super.dispose();
  }
} 