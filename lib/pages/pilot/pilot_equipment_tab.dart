import 'package:flutter/material.dart';
import '../../model/equipment_group_model.dart';
import '../../services/equipment_group_service.dart';
import 'pilot_equipment_group_detail_screen.dart';

class PilotEquipmentTab extends StatefulWidget {
  const PilotEquipmentTab({Key? key}) : super(key: key);

  @override
  State<PilotEquipmentTab> createState() => _PilotEquipmentTabState();
}

class _PilotEquipmentTabState extends State<PilotEquipmentTab> {
  final EquipmentGroupService _equipmentGroupService = EquipmentGroupService();

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _border    = Color(0xFFE8EAF6);

  static const _avatarBgs = [
    Color(0xFFEEF2FF), Color(0xFFE8F5E9),
    Color(0xFFFFF3E0), Color(0xFFFCE4EC), Color(0xFFE3F2FD),
  ];
  static const _avatarFgs = [
    Color(0xFF3D5AFE), Color(0xFF2E7D32),
    Color(0xFFE65100), Color(0xFFC62828), Color(0xFF1565C0),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: StreamBuilder<List<EquipmentGroupModel>>(
        stream: _equipmentGroupService.getAllGroups(),
        builder: (context, snapshot) {
          final groups = snapshot.data ?? [];

          return CustomScrollView(
            slivers: [
              _buildAppBar(groups.length),
              if (snapshot.connectionState == ConnectionState.waiting)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                        color: _accent, strokeWidth: 2.5),
                  ),
                )
              else if (snapshot.hasError)
                SliverFillRemaining(
                    child: _buildError(snapshot.error.toString()))
              else if (groups.isEmpty)
                SliverFillRemaining(child: _buildEmpty())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          _buildGroupCard(groups[index], index),
                      childCount: groups.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ── App bar ───────────────────────────────────────────────
  Widget _buildAppBar(int count) {
    return SliverAppBar(
      expandedHeight: 90,
      pinned: true,
      elevation: 0,
      backgroundColor: _indigo,
      automaticallyImplyLeading: false,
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
                    'Equipment Groups',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count group${count == 1 ? '' : 's'} available',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 20, bottom: 14),
      ),
    );
  }

  // ── Group card ────────────────────────────────────────────
  Widget _buildGroupCard(EquipmentGroupModel group, int index) {
    final avatarBg = _avatarBgs[index % _avatarBgs.length];
    final avatarFg = _avatarFgs[index % _avatarFgs.length];
    final count = group.equipmentIds.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            PageRouteBuilder(
              pageBuilder: (_, animation, __) =>
                  PilotEquipmentGroupDetailScreen(
                groupName: group.groupName,
                equipmentIds: group.equipmentIds,
              ),
              transitionsBuilder: (_, animation, __, child) =>
                  SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                    parent: animation, curve: Curves.easeOutCubic)),
                child: child,
              ),
              transitionDuration: const Duration(milliseconds: 300),
            ),
          ),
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
                // Icon avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: avatarBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Icon(Icons.workspaces_rounded,
                        color: avatarFg, size: 22),
                  ),
                ),
                const SizedBox(width: 14),
                // Name + item count
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.groupName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$count item${count == 1 ? '' : 's'}',
                        style: const TextStyle(
                            fontSize: 12, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Count badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _accent,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFFBDBDBD), size: 18),
              ],
            ),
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
            child: const Icon(Icons.workspaces_rounded,
                color: _accent, size: 34),
          ),
          const SizedBox(height: 16),
          const Text(
            'No equipment groups available',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _textDark),
          ),
          const SizedBox(height: 6),
          const Text(
            'Groups will appear here once created',
            style: TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }

  // ── Error state ───────────────────────────────────────────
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
          const Text(
            'Something went wrong',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _textDark),
          ),
          const SizedBox(height: 6),
          Text(
            error,
            style: const TextStyle(fontSize: 12, color: _textGrey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}