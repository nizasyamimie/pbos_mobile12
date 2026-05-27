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

  static const List<String> _validStatuses = ['good', 'damaged', 'retired'];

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

  // ── Status config ──────────────────────────────────────────
  static _StatusCfg _statusCfg(String status) {
    switch (status) {
      case 'good':
        return const _StatusCfg(
          label: 'GOOD',
          color: Color(0xFF2E7D32),
          bg: Color(0xFFE8F5E9),
        );
      case 'damaged':
        return const _StatusCfg(
          label: 'DAMAGED',
          color: Color(0xFFD32F2F),
          bg: Color(0xFFFFEBEE),
        );
      case 'retired':
        return const _StatusCfg(
          label: 'RETIRED',
          color: Color(0xFF757575),
          bg: Color(0xFFF5F5F5),
        );
      default:
        return const _StatusCfg(
          label: 'UNKNOWN',
          color: Color(0xFF757575),
          bg: Color(0xFFF5F5F5),
        );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    try {
      setState(() => _isLoading = true);
      final List<EquipmentModel> list = [];
      for (final id in widget.equipmentIds) {
        final eq = await _equipmentService.getEquipmentById(id);
        if (eq != null) {
          list.add(eq);
          _updatedStatuses[eq.id] = eq.status;
        }
      }
      if (mounted) setState(() { _equipmentList = list; _isLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorSnackbar('Error loading equipment: $e');
      }
    }
  }

  void _showStatusDialog(EquipmentModel equipment) {
    final raw = _updatedStatuses[equipment.id] ?? equipment.status;
    String selected = _validStatuses.contains(raw) ? raw : 'good';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final cfg = _statusCfg(selected);
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            contentPadding: EdgeInsets.zero,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dialog header
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  decoration: const BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: Color(0xFFE8EAF6))),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.tune_rounded,
                            color: _accent, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Update Status',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                            ),
                            Text(
                              equipment.name,
                              style: const TextStyle(
                                  fontSize: 12, color: _textGrey),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Status options
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: _validStatuses.map((status) {
                      final c = _statusCfg(status);
                      final isSelected = selected == status;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onTap: () =>
                              setDialogState(() => selected = status),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? c.bg : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? c.color.withOpacity(0.4)
                                    : _border,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? c.color
                                        : _textGrey,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  c.label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color:
                                        isSelected ? c.color : _textMid,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const Spacer(),
                                if (isSelected)
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: c.color,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 13),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                // Actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _textMid,
                            side: const BorderSide(color: _border),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            try {
                              await FirebaseFirestore.instance
                                  .collection('equipment')
                                  .doc(equipment.id)
                                  .update({
                                'status': selected,
                                'updatedAt': FieldValue.serverTimestamp(),
                              });
                              if (mounted) {
                                setState(() =>
                                    _updatedStatuses[equipment.id] =
                                        selected);
                                Navigator.pop(context);
                                _showSuccessSnackbar(
                                    '${equipment.name} updated to ${_statusCfg(selected).label}');
                              }
                            } catch (e) {
                              if (mounted) {
                                Navigator.pop(context);
                                _showErrorSnackbar('Error: $e');
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _statusCfg(selected).color,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('Save',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(
                    color: _accent, strokeWidth: 2.5),
              ),
            )
          else if (_equipmentList.isEmpty)
            SliverFillRemaining(child: _buildEmpty())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _buildEquipmentCard(_equipmentList[index], index),
                  childCount: _equipmentList.length,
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
                  Text(
                    widget.groupName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${widget.equipmentIds.length} item${widget.equipmentIds.length == 1 ? '' : 's'} in group',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 13),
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

  // ── Equipment card ────────────────────────────────────────
  Widget _buildEquipmentCard(EquipmentModel equipment, int index) {
    final currentStatus =
        _updatedStatuses[equipment.id] ?? equipment.status;
    final cfg = _statusCfg(currentStatus);
    final avatarBg = _avatarBgs[index % _avatarBgs.length];
    final avatarFg = _avatarFgs[index % _avatarFgs.length];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: avatarBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    equipment.name.isNotEmpty
                        ? equipment.name[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: avatarFg,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Name + type
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      equipment.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    if (equipment.type.isNotEmpty)
                      Text(
                        equipment.type,
                        style: const TextStyle(
                            fontSize: 12, color: _textGrey),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Status badge + edit button
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Status pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cfg.bg,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: cfg.color.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: cfg.color,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          cfg.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: cfg.color,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Edit button
                  GestureDetector(
                    onTap: () => _showStatusDialog(equipment),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.edit_outlined,
                          color: _accent, size: 15),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────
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
          const Text('No equipment in this group',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 6),
          const Text('This group has no items assigned',
              style: TextStyle(fontSize: 13, color: _textGrey)),
        ],
      ),
    );
  }

  // ── Snackbars ─────────────────────────────────────────────
  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_outline_rounded,
              color: Color(0xFF4CAF50), size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: const Color(0xFF1A1A2E),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline_rounded,
              color: Color(0xFFEF5350), size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: const Color(0xFF1A1A2E),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

// ── Status config data class ───────────────────────────────────
class _StatusCfg {
  final String label;
  final Color color;
  final Color bg;
  const _StatusCfg(
      {required this.label, required this.color, required this.bg});
}