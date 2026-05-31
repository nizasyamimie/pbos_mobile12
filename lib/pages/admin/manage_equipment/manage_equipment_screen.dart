import 'package:flutter/material.dart';
import '../../../model/equipment_group_model.dart';
import '../../../model/equipment_model.dart';
import '../../../services/equipment_group_service.dart';
import '../../../services/equipment_service.dart';
import 'add_equipment_screen.dart';
import 'create_group_screen.dart';
import 'equipment_detail_screen.dart';
import '../logout.dart'; // for AppBarWithLogout

// ──────────────────────────────────────────────────────────────
// Shared design tokens
// ──────────────────────────────────────────────────────────────
class _T {
  static const indigo    = Color(0xFF1A237E);
  static const indigoMid = Color(0xFF3949AB);
  static const accent    = Color(0xFF3D5AFE);
  static const bg        = Color(0xFFF5F6FA);
  static const cardBg    = Colors.white;
  static const textDark  = Color(0xFF1A1A2E);
  static const textGrey  = Color(0xFF9E9E9E);
  static const textMid   = Color(0xFF757575);

  static const avatarBgs = [
    Color(0xFFEEF2FF), Color(0xFFE8F5E9),
    Color(0xFFFFF3E0), Color(0xFFFCE4EC), Color(0xFFE3F2FD),
  ];
  static const avatarFgs = [
    Color(0xFF3D5AFE), Color(0xFF2E7D32),
    Color(0xFFE65100), Color(0xFFC62828), Color(0xFF1565C0),
  ];
}

// ──────────────────────────────────────────────────────────────
// Root screen
// ──────────────────────────────────────────────────────────────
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
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _T.bg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _T.accent,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _tabController.index == 0
                ? const AddEquipmentScreen()
                : const CreateGroupScreen(),
          ),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [_buildAppBar()],
        body: TabBarView(
          controller: _tabController,
          children: const [
            AllEquipmentTab(),
            EquipmentGroupsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      elevation: 0,
      backgroundColor: _T.indigo,
      actions: [
    IconButton(
      icon: const Icon(Icons.logout, color: Colors.white),
      onPressed: () => AppBarWithLogout.handleLogout(context),
    ),
  ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_T.indigo, _T.indigoMid],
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
                    'Equipment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _tabController.index == 0
                        ? 'All equipment items'
                        : 'Equipment groups',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withOpacity(0.55),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        tabs: const [
          Tab(text: 'All Equipment'),
          Tab(text: 'Groups'),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// All Equipment tab
// ──────────────────────────────────────────────────────────────
class AllEquipmentTab extends StatefulWidget {
  const AllEquipmentTab({Key? key}) : super(key: key);

  @override
  State<AllEquipmentTab> createState() => _AllEquipmentTabState();
}

class _AllEquipmentTabState extends State<AllEquipmentTab> {
  final EquipmentService _equipmentService = EquipmentService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EquipmentModel>>(
      stream: _equipmentService.getAllEquipment(),
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final items = _searchQuery.isEmpty
            ? all
            : all
                .where((e) =>
                    e.name.toLowerCase().contains(_searchQuery) ||
                    e.type.toLowerCase().contains(_searchQuery))
                .toList();

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildSearchBar()),
            if (snapshot.connectionState == ConnectionState.waiting)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                      color: _T.accent, strokeWidth: 2.5),
                ),
              )
            else if (snapshot.hasError)
              SliverFillRemaining(
                  child: _buildError(snapshot.error.toString()))
            else if (items.isEmpty)
              SliverFillRemaining(
                child: _buildEmpty(
                  icon: Icons.construction_rounded,
                  title: _searchQuery.isEmpty
                      ? 'No equipment found'
                      : 'No matches found',
                  subtitle: _searchQuery.isEmpty
                      ? 'Tap + to add your first item'
                      : 'Try a different search term',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _EquipmentCard(equipment: items[index], index: index),
                    childCount: items.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
          style: const TextStyle(fontSize: 14, color: _T.textDark),
          decoration: InputDecoration(
            hintText: 'Search by name or type…',
            hintStyle: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 14),
            prefixIcon: const Icon(Icons.search_rounded,
                color: Color(0xFF9E9E9E), size: 20),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Color(0xFF9E9E9E), size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}

// ── Equipment card ────────────────────────────────────────────
class _EquipmentCard extends StatelessWidget {
  final EquipmentModel equipment;
  final int index;

  const _EquipmentCard({required this.equipment, required this.index});

  Color get _statusColor {
    switch (equipment.status.toLowerCase()) {
      case 'good':
        return const Color(0xFF2E7D32);
      case 'damaged':
        return const Color(0xFF1565C0);
      case 'retired':
        return const Color(0xFFE65100);
      default:
        return const Color(0xFF757575);
    }
  }

  Color get _statusBg {
    switch (equipment.status.toLowerCase()) {
      case 'good':
        return const Color(0xFFE8F5E9);
      case 'damaged':
        return const Color(0xFFE3F2FD);
      case 'retired':
        return const Color(0xFFFFF3E0);
      default:
        return const Color(0xFFF5F5F5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final equipmentService = EquipmentService();
    final avatarBg = _T.avatarBgs[index % _T.avatarBgs.length];
    final avatarFg = _T.avatarFgs[index % _T.avatarFgs.length];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (_, animation, __) =>
                  EquipmentDetailScreen(equipmentId: equipment.id),
              transitionsBuilder: (_, animation, __, child) => SlideTransition(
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
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        equipment.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _T.textDark,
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
                                fontSize: 12, color: _T.textGrey),
                          ),
                          if (equipment.serialNumber != null) ...[
                            const Text(' · ',
                                style: TextStyle(
                                    fontSize: 12, color: _T.textGrey)),
                            Flexible(
                              child: Text(
                                equipment.serialNumber!,
                                style: const TextStyle(
                                    fontSize: 12, color: _T.textGrey),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Status + menu
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StatusBadge(
                        label: equipment.status,
                        color: _statusColor,
                        bg: _statusBg),
                    const SizedBox(height: 6),
                    _CardMenu(
                      onEdit: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EquipmentDetailScreen(
                              equipmentId: equipment.id),
                        ),
                      ),
                      onDelete: () async {
                        final confirmed = await _showDeleteDialog(context);
                        if (confirmed && context.mounted) {
                          await equipmentService.deleteEquipment(equipment.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Row(children: [
                                  Icon(Icons.check_circle_outline_rounded,
                                      color: Color(0xFF4CAF50), size: 16),
                                  SizedBox(width: 8),
                                  Text('Equipment deleted'),
                                ]),
                                backgroundColor: _T.textDark,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _showDeleteDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Delete Equipment',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: _T.textDark)),
            content: const Text(
                'Are you sure you want to delete this equipment item?',
                style: TextStyle(color: _T.textMid, fontSize: 14)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel',
                    style: TextStyle(color: _T.textGrey)),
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
  }
}

// ──────────────────────────────────────────────────────────────
// Equipment Groups tab
// ──────────────────────────────────────────────────────────────
class EquipmentGroupsTab extends StatelessWidget {
  const EquipmentGroupsTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final groupService = EquipmentGroupService();

    return StreamBuilder<List<EquipmentGroupModel>>(
      stream: groupService.getAllGroups(),
      builder: (context, snapshot) {
        final groups = snapshot.data ?? [];

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
                color: _T.accent, strokeWidth: 2.5),
          );
        }
        if (snapshot.hasError) {
          return _buildError(snapshot.error.toString());
        }
        if (groups.isEmpty) {
          return _buildEmpty(
            icon: Icons.workspaces_rounded,
            title: 'No groups yet',
            subtitle: 'Tap + to create your first group',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) =>
              _GroupCard(group: groups[index], index: index),
        );
      },
    );
  }
}

// ── Group card ────────────────────────────────────────────────
class _GroupCard extends StatelessWidget {
  final EquipmentGroupModel group;
  final int index;

  const _GroupCard({required this.group, required this.index});

  @override
  Widget build(BuildContext context) {
    final avatarBg = _T.avatarBgs[index % _T.avatarBgs.length];
    final avatarFg = _T.avatarFgs[index % _T.avatarFgs.length];
    final count = group.equipmentIds.length;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateGroupScreen(group: group),
            ),
          );
        },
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
            // Name + count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.groupName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _T.textDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$count item${count == 1 ? '' : 's'}',
                    style: const TextStyle(
                        fontSize: 12, color: _T.textGrey),
                  ),
                ],
              ),
            ),
            // Count badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _T.accent,
                ),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded,
                  color: Color(0xFFBDBDBD), size: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) async {
                if (value == 'edit') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateGroupScreen(group: group),
                    ),
                  );
                } else if (value == 'delete') {
                  final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          title: const Text('Delete Group',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          content: const Text(
                            'Delete this equipment group? This cannot be undone.',
                            style: TextStyle(fontSize: 14),
                          ),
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
                  await EquipmentGroupService().deleteGroup(group.id);
                  if (context.mounted) {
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
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFFBDBDBD), size: 18),
          ],
        ),
      ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Shared small widgets
// ──────────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _StatusBadge(
      {required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardMenu extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CardMenu({required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: const Icon(Icons.more_vert_rounded, color: Color(0xFFBDBDBD)),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'edit',
            child: Row(children: const [
              Icon(Icons.edit_outlined, size: 16, color: _T.textMid),
              SizedBox(width: 10),
              Text('Edit', style: TextStyle(fontSize: 14)),
            ]),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(children: const [
              Icon(Icons.delete_outline_rounded,
                  size: 16, color: Color(0xFFD32F2F)),
              SizedBox(width: 10),
              Text('Delete',
                  style: TextStyle(
                      fontSize: 14, color: Color(0xFFD32F2F))),
            ]),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Shared state widgets (used in both tabs)
// ──────────────────────────────────────────────────────────────
Widget _buildEmpty(
    {required IconData icon,
    required String title,
    required String subtitle}) {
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
          child: Icon(icon, color: _T.accent, size: 34),
        ),
        const SizedBox(height: 16),
        Text(title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _T.textDark)),
        const SizedBox(height: 6),
        Text(subtitle,
            style: const TextStyle(fontSize: 13, color: _T.textGrey)),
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
                color: _T.textDark)),
        const SizedBox(height: 6),
        Text(error,
            style: const TextStyle(fontSize: 12, color: _T.textGrey),
            textAlign: TextAlign.center),
      ],
    ),
  );
}