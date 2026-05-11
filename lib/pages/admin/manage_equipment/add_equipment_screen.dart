import 'package:flutter/material.dart';
import '../../../services/equipment_service.dart';

class AddEquipmentScreen extends StatefulWidget {
  const AddEquipmentScreen({Key? key}) : super(key: key);

  @override
  State<AddEquipmentScreen> createState() => _AddEquipmentScreenState();
}

class _AddEquipmentScreenState extends State<AddEquipmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _serialController = TextEditingController();
  String _selectedType = 'glider';
  String _selectedStatus = 'available';
  DateTime? _lastMaintenanceDate;
  bool _isLoading = false;

  final EquipmentService _equipmentService = EquipmentService();

  static const equipmentTypes = ['glider', 'harness', 'helmet', 'radio'];
  static const equipmentStatuses = ['available', 'in_use', 'maintenance'];

  // ── Design tokens (matching ManageCustomersScreen) ─────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _textMid   = Color(0xFF757575);
  static const _border    = Color(0xFFE8EAF6);

  // ── Type icons ─────────────────────────────────────────────
  static const _typeIcons = {
    'glider'  : Icons.paragliding_rounded,
    'harness' : Icons.accessibility_new_rounded,
    'helmet'  : Icons.sports_motorsports_rounded,
    'radio'   : Icons.radio_rounded,
  };

  // ── Status config ──────────────────────────────────────────
  static const _statusColors = {
    'available'  : Color(0xFF2E7D32),
    'in_use'     : Color(0xFF1565C0),
    'maintenance': Color(0xFFE65100),
  };
  static const _statusBgs = {
    'available'  : Color(0xFFE8F5E9),
    'in_use'     : Color(0xFFE3F2FD),
    'maintenance': Color(0xFFFFF3E0),
  };
  static const _statusLabels = {
    'available'  : 'Available',
    'in_use'     : 'In Use',
    'maintenance': 'Maintenance',
  };

  @override
  void dispose() {
    _nameController.dispose();
    _serialController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Section: Details ──────────────────────
                    _sectionLabel('EQUIPMENT DETAILS'),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _nameController,
                      label: 'Name',
                      hint: 'e.g. Wing Alpha Pro',
                      icon: Icons.label_outline_rounded,
                      isRequired: true,
                      validator: (v) =>
                          v?.trim().isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _serialController,
                      label: 'Serial Number',
                      hint: 'e.g. SN-00123',
                      icon: Icons.tag_rounded,
                    ),
                    const SizedBox(height: 20),
                    _divider(),
                    const SizedBox(height: 20),

                    // ── Section: Type ─────────────────────────
                    _sectionLabel('TYPE'),
                    const SizedBox(height: 12),
                    _buildTypeSelector(),
                    const SizedBox(height: 20),
                    _divider(),
                    const SizedBox(height: 20),

                    // ── Section: Status ───────────────────────
                    _sectionLabel('STATUS'),
                    const SizedBox(height: 12),
                    _buildStatusSelector(),
                    const SizedBox(height: 20),
                    _divider(),
                    const SizedBox(height: 20),

                    // ── Section: Maintenance ──────────────────
                    _sectionLabel('LAST MAINTENANCE'),
                    const SizedBox(height: 12),
                    _buildDatePicker(),
                    const SizedBox(height: 32),

                    // ── Submit ────────────────────────────────
                    _buildSubmitButton(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── App bar ───────────────────────────────────────────────
  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 90,
      pinned: true,
      elevation: 0,
      backgroundColor: _indigo,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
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
                children: [
                  const Text(
                    'Add Equipment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fill in the details below',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65), fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 56, bottom: 14),
      ),
    );
  }

  // ── Section label ─────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: _textMid,
      ),
    );
  }

  Widget _divider() => Container(height: 1, color: _border);

  // ── Text field ────────────────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isRequired = false,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        style: const TextStyle(fontSize: 14, color: _textDark),
        decoration: InputDecoration(
          labelText: isRequired ? '$label *' : label,
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 13),
          labelStyle: const TextStyle(color: _textGrey, fontSize: 13),
          prefixIcon: Icon(icon, color: _textGrey, size: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _accent, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: Color(0xFFD32F2F), width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: Color(0xFFD32F2F), width: 1.5),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ── Type selector ─────────────────────────────────────────
  Widget _buildTypeSelector() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: equipmentTypes.map((type) {
        final selected = _selectedType == type;
        return GestureDetector(
          onTap: () => setState(() => _selectedType = type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? _accent : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? _accent : _border,
                width: 1.5,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: _accent.withOpacity(0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 4,
                      )
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _typeIcons[type] ?? Icons.device_unknown_rounded,
                  size: 16,
                  color: selected ? Colors.white : _textMid,
                ),
                const SizedBox(width: 8),
                Text(
                  _capitalize(type),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? Colors.white : _textMid,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Status selector ───────────────────────────────────────
  Widget _buildStatusSelector() {
    return Column(
      children: equipmentStatuses.map((status) {
        final selected = _selectedStatus == status;
        final color = _statusColors[status] ?? _textMid;
        final bg = _statusBgs[status] ?? const Color(0xFFF5F5F5);
        final label = _statusLabels[status] ?? status;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => setState(() => _selectedStatus = status),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: selected ? bg : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? color.withOpacity(0.4) : _border,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? color : _textGrey,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? color : _textMid,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Colors.white, size: 13),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Date picker ───────────────────────────────────────────
  Widget _buildDatePicker() {
    final hasDate = _lastMaintenanceDate != null;
    return GestureDetector(
      onTap: _pickLastMaintenanceDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasDate ? _accent.withOpacity(0.4) : _border,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 18,
              color: hasDate ? _accent : _textGrey,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasDate
                    ? _formatDate(_lastMaintenanceDate!)
                    : 'Select date',
                style: TextStyle(
                  fontSize: 14,
                  color: hasDate ? _textDark : _textGrey,
                  fontWeight:
                      hasDate ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            if (hasDate)
              GestureDetector(
                onTap: () => setState(() => _lastMaintenanceDate = null),
                child: const Icon(Icons.close_rounded,
                    color: _textGrey, size: 18),
              )
            else
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFFBDBDBD), size: 18),
          ],
        ),
      ),
    );
  }

  // ── Submit button ─────────────────────────────────────────
  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _addEquipment,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          disabledBackgroundColor: _accent.withOpacity(0.5),
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: _accent.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_circle_outline_rounded, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Add Equipment',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────
  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} / '
      '${d.month.toString().padLeft(2, '0')} / '
      '${d.year}';

  Future<void> _pickLastMaintenanceDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _lastMaintenanceDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _accent,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: _textDark,
          ),
        ),
        child: child!,
      ),
    );
    if (selected != null) setState(() => _lastMaintenanceDate = selected);
  }

  Future<void> _addEquipment() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await _equipmentService.addEquipment(
        name: _nameController.text.trim(),
        type: _selectedType,
        status: _selectedStatus,
        serialNumber: _serialController.text.trim().isEmpty
            ? null
            : _serialController.text.trim(),
        lastMaintenanceDate: _lastMaintenanceDate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_outline_rounded,
                color: Color(0xFF4CAF50), size: 16),
            SizedBox(width: 8),
            Text('Equipment added successfully'),
          ]),
          backgroundColor: const Color(0xFF1A1A2E),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.error_outline_rounded,
                color: Color(0xFFEF5350), size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text('Error: $e')),
          ]),
          backgroundColor: const Color(0xFF1A1A2E),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}