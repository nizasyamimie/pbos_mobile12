import 'package:flutter/material.dart';
import '../../../model/equipment_group_model.dart';
import '../../../model/equipment_model.dart';
import '../../../services/equipment_group_service.dart';
import '../../../services/equipment_service.dart';

class CreateGroupScreen extends StatefulWidget {
  final EquipmentGroupModel? group;

  const CreateGroupScreen({Key? key, this.group}) : super(key: key);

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
  bool _isDeleting = false;

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _textMid   = Color(0xFF757575);
  static const _border    = Color(0xFFE8EAF6);

  static const _avatarBgs = [
    Color(0xFFEEF2FF), Color(0xFFE8F5E9),
    Color(0xFFFFF3E0), Color(0xFFFCE4EC), Color(0xFFE3F2FD),
  ];
  static const _avatarFgs = [
    Color(0xFF3D5AFE), Color(0xFF2E7D32),
    Color(0xFFE65100), Color(0xFFC62828), Color(0xFF1565C0),
  ];

  static const _statusColors = {
    'available'  : Color(0xFF2E7D32),
    'in_use'     : Color(0xFF1565C0),
    'in use'     : Color(0xFF1565C0),
    'maintenance': Color(0xFFE65100),
  };
  static const _statusBgs = {
    'available'  : Color(0xFFE8F5E9),
    'in_use'     : Color(0xFFE3F2FD),
    'in use'     : Color(0xFFE3F2FD),
    'maintenance': Color(0xFFFFF3E0),
  };

  @override
  void initState() {
    super.initState();
    final group = widget.group;
    if (group != null) {
      _groupNameController.text = group.groupName;
      _selectedEquipmentIds.addAll(group.equipmentIds);
    }
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionLabel('GROUP NAME'),
                        const SizedBox(height: 12),
                        _buildNameField(),
                        const SizedBox(height: 20),
                        _divider(),
                        const SizedBox(height: 20),
                        _buildSelectionHeader(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                _buildEquipmentList(),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildSaveBar(),
    );
  }

  // ── Header ────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_indigo, _indigoMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
                onPressed: () => Navigator.pop(context),
                splashRadius: 22,
              ),
              const SizedBox(width: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create Group',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Name your group and pick equipment',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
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

  // ── Group name field ──────────────────────────────────────
  Widget _buildNameField() {
    return Form(
      key: _formKey,
      child: Container(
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
          controller: _groupNameController,
          validator: (v) =>
              v?.trim().isEmpty ?? true ? 'Group name is required' : null,
          style: const TextStyle(fontSize: 14, color: _textDark),
          decoration: InputDecoration(
            labelText: 'Group Name *',
            hintText: 'e.g. Advanced Gear Set',
            hintStyle:
                const TextStyle(color: Color(0xFFBDBDBD), fontSize: 13),
            labelStyle: const TextStyle(color: _textGrey, fontSize: 13),
            prefixIcon: const Icon(Icons.workspaces_rounded,
                color: _textGrey, size: 18),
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
      ),
    );
  }

  // ── Selection header with count badge ─────────────────────
  Widget _buildSelectionHeader() {
    return Row(
      children: [
        _sectionLabel('SELECT EQUIPMENT'),
        const Spacer(),
        if (_selectedEquipmentIds.isNotEmpty)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '${_selectedEquipmentIds.length} selected',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _accent,
              ),
            ),
          ),
      ],
    );
  }

  // ── Equipment list ────────────────────────────────────────
  Widget _buildEquipmentList() {
    return StreamBuilder<List<EquipmentModel>>(
      stream: _equipmentService.getAllEquipment(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(
                  color: _accent, strokeWidth: 2.5),
            ),
          );
        }

        if (snapshot.hasError) {
          return SliverFillRemaining(
            child: _buildError(snapshot.error.toString()),
          );
        }

        final list = snapshot.data ?? [];

        if (list.isEmpty) {
          return SliverFillRemaining(child: _buildEmpty());
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _EquipmentCheckCard(
                equipment: list[index],
                index: index,
                selected:
                    _selectedEquipmentIds.contains(list[index].id),
                onToggle: (checked) => setState(() {
                  if (checked) {
                    _selectedEquipmentIds.add(list[index].id);
                  } else {
                    _selectedEquipmentIds.remove(list[index].id);
                  }
                }),
                avatarBg: _avatarBgs[index % _avatarBgs.length],
                avatarFg: _avatarFgs[index % _avatarFgs.length],
                statusColor: _statusColors[
                        list[index].status.toLowerCase()] ??
                    _textGrey,
                statusBg: _statusBgs[
                        list[index].status.toLowerCase()] ??
                    const Color(0xFFF5F5F5),
              ),
              childCount: list.length,
            ),
          ),
        );
      },
    );
  }

  // ── Save bar ──────────────────────────────────────────────
  Widget _buildSaveBar() {
    final isBusy = _isSaving || _isDeleting;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.group != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : _deleteGroup,
                  icon: const Icon(Icons.delete_outline_rounded,
                      size: 18, color: Color(0xFFD32F2F)),
                  label: const Text('Delete Group',
                      style: TextStyle(
                        color: Color(0xFFD32F2F),
                        fontWeight: FontWeight.w600,
                      )),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFEF9A9A)),
                    foregroundColor: const Color(0xFFD32F2F),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: isBusy ? null : _saveGroup,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                disabledBackgroundColor: _accent.withOpacity(0.5),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: isBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.save_rounded, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          _selectedEquipmentIds.isEmpty
                              ? 'Save Group'
                              : 'Save Group (${_selectedEquipmentIds.length})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Empty / error states ──────────────────────────────────
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.construction_rounded,
                color: _accent, size: 34),
          ),
          const SizedBox(height: 16),
          const Text('No equipment available',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 6),
          const Text('Add equipment first before creating a group',
              style: TextStyle(fontSize: 13, color: _textGrey)),
        ],
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: Color(0xFFD32F2F), size: 34),
          ),
          const SizedBox(height: 16),
          const Text('Something went wrong',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 6),
          Text(error,
              style: const TextStyle(fontSize: 12, color: _textGrey),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // ── Save logic ────────────────────────────────────────────
  Future<void> _saveGroup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      if (widget.group == null) {
        await _groupService.createGroup(
          groupName: _groupNameController.text.trim(),
          equipmentIds: _selectedEquipmentIds.toList(),
        );
      } else {
        await _groupService.updateGroup(
          groupId: widget.group!.id,
          groupName: _groupNameController.text.trim(),
          equipmentIds: _selectedEquipmentIds.toList(),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_outline_rounded,
                color: Color(0xFF4CAF50), size: 16),
            const SizedBox(width: 8),
            Text(widget.group == null
                ? 'Equipment group created'
                : 'Equipment group updated'),
          ]),
          backgroundColor: const Color(0xFF1A1A2E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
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
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteGroup() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Text('Delete Group',
                style: TextStyle(fontWeight: FontWeight.w700)),
            content: const Text(
                'Are you sure you want to delete this equipment group?',
                style: TextStyle(fontSize: 14)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F)),
                child: const Text('Delete',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    setState(() => _isDeleting = true);
    try {
      await _groupService.deleteGroup(widget.group!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_outline_rounded,
                color: Color(0xFF4CAF50), size: 16),
            SizedBox(width: 8),
            Text('Equipment group deleted'),
          ]),
          backgroundColor: const Color(0xFF1A1A2E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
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
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }
}

// ──────────────────────────────────────────────────────────────
// Equipment check card
// ──────────────────────────────────────────────────────────────
class _EquipmentCheckCard extends StatelessWidget {
  final EquipmentModel equipment;
  final int index;
  final bool selected;
  final ValueChanged<bool> onToggle;
  final Color avatarBg;
  final Color avatarFg;
  final Color statusColor;
  final Color statusBg;

  static const _accent   = Color(0xFF3D5AFE);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF9E9E9E);
  static const _border   = Color(0xFFE8EAF6);

  const _EquipmentCheckCard({
    required this.equipment,
    required this.index,
    required this.selected,
    required this.onToggle,
    required this.avatarBg,
    required this.avatarFg,
    required this.statusColor,
    required this.statusBg,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => onToggle(!selected),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEEF2FF) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _accent.withOpacity(0.4) : _border,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? _accent.withOpacity(0.12) : avatarBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    equipment.name.isNotEmpty
                        ? equipment.name[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: selected ? _accent : avatarFg,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Name + type + status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      equipment.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected ? _accent : _textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          equipment.type,
                          style: const TextStyle(
                              fontSize: 12, color: _textGrey),
                        ),
                        const Text(' · ',
                            style: TextStyle(
                                fontSize: 12, color: _textGrey)),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          equipment.status,
                          style: TextStyle(
                              fontSize: 12, color: statusColor),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Custom checkbox
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: selected ? _accent : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected ? _accent : const Color(0xFFBDBDBD),
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 14)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}