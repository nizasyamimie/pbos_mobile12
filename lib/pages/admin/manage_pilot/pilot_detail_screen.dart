import 'package:flutter/material.dart';
import '../../../services/pilot_service.dart';
import '../../../model/pilot_model.dart';

class PilotDetailScreen extends StatefulWidget {
  final String pilotId;

  const PilotDetailScreen({Key? key, required this.pilotId}) : super(key: key);

  @override
  State<PilotDetailScreen> createState() => _PilotDetailScreenState();
}

class _PilotDetailScreenState extends State<PilotDetailScreen>
    with SingleTickerProviderStateMixin {
  final PilotService _pilotService = PilotService();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseController = TextEditingController();
  final _experienceController = TextEditingController();

  bool _isLoading = true;
  bool _isActive = true;
  bool _isSaving = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Theme colors — deep teal/slate aviation palette
  static const _dark = Color(0xFF0D1B2A);
  static const _mid = Color(0xFF1B3A5C);
  static const _accent = Color(0xFF00B4D8);
  static const _accentDark = Color(0xFF0096B4);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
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
        _fadeController.forward();
      }
    } catch (e) {
      if (mounted) _showSnack('Error loading pilot: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updatePilot() async {
    setState(() => _isSaving = true);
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
      _showSnack('Pilot updated successfully');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Failed to update: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleRetire() async {
    try {
      if (_isActive) {
        await _pilotService.retirePilot(widget.pilotId);
      } else {
        await _pilotService.reactivatePilot(widget.pilotId);
      }
      if (!mounted) return;
      setState(() => _isActive = !_isActive);
      _showSnack(_isActive ? 'Pilot reactivated' : 'Pilot retired');
      _loadPilot();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Error: $e', isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? const Color(0xFFD32F2F) : const Color(0xFF00897B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String get _initials {
    final parts = _nameController.text.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return parts.isNotEmpty && parts.first.isNotEmpty
        ? parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase()
        : '?';
  }

  String get _experienceLabel {
    final val = int.tryParse(_experienceController.text.trim());
    if (val == null) return '—';
    return '$val yr${val == 1 ? '' : 's'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _accent, strokeWidth: 2.5),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: CustomScrollView(
                slivers: [
                  _buildSliverAppBar(),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStatsRow(),
                          const SizedBox(height: 24),
                          _buildSectionLabel('Personal Info'),
                          const SizedBox(height: 10),
                          _buildPersonalCard(),
                          const SizedBox(height: 24),
                          _buildSectionLabel('Flight Credentials'),
                          const SizedBox(height: 10),
                          _buildCredentialsCard(),
                          const SizedBox(height: 32),
                          _buildSaveButton(),
                          const SizedBox(height: 12),
                          _buildRetireButton(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 230,
      pinned: true,
      elevation: 0,
      backgroundColor: _dark,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: CircleAvatar(
          backgroundColor: Colors.white.withOpacity(0.12),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: CircleAvatar(
            backgroundColor: Colors.white.withOpacity(0.12),
            child: IconButton(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),
              onPressed: () {},
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 14),
        title: const Text(
          'Pilot Details',
          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_dark, _mid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Decorative circles
              Positioned(
                right: -30,
                top: -20,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _accent.withOpacity(0.07),
                  ),
                ),
              ),
              Positioned(
                right: 40,
                top: 30,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _accent.withOpacity(0.07),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          // Avatar
                          ListenableBuilder(
                            listenable: _nameController,
                            builder: (_, __) => Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: _accent.withOpacity(0.18),
                                border: Border.all(
                                  color: _accent.withOpacity(0.4),
                                  width: 1.5,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  _initials,
                                  style: const TextStyle(
                                    color: _accent,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ListenableBuilder(
                                  listenable: _nameController,
                                  builder: (_, __) => Text(
                                    _nameController.text.isNotEmpty
                                        ? _nameController.text
                                        : 'Pilot',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                ListenableBuilder(
                                  listenable: _licenseController,
                                  builder: (_, __) => Text(
                                    _licenseController.text.isNotEmpty
                                        ? 'License: ${_licenseController.text}'
                                        : 'No license on file',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _buildStatusChip(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _isActive
            ? Colors.greenAccent.withOpacity(0.15)
            : Colors.orangeAccent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: _isActive
              ? Colors.greenAccent.withOpacity(0.4)
              : Colors.orangeAccent.withOpacity(0.4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isActive ? Colors.greenAccent : Colors.orangeAccent,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _isActive ? 'Active' : 'Retired',
            style: TextStyle(
              color: _isActive ? Colors.greenAccent : Colors.orangeAccent,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _buildStatCard(
          icon: Icons.flight_takeoff_rounded,
          label: 'Experience',
          valueBuilder: () => ListenableBuilder(
            listenable: _experienceController,
            builder: (_, __) => Text(
              _experienceLabel,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0D1B2A),
              ),
            ),
          ),
          color: const Color(0xFFE0F7FA),
          iconColor: _accentDark,
        ),
        const SizedBox(width: 12),
        _buildStatCard(
          icon: Icons.badge_outlined,
          label: 'License',
          valueBuilder: () => ListenableBuilder(
            listenable: _licenseController,
            builder: (_, __) => Text(
              _licenseController.text.isNotEmpty ? 'On file' : 'None',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _licenseController.text.isNotEmpty
                    ? const Color(0xFF0D1B2A)
                    : const Color(0xFF9E9E9E),
              ),
            ),
          ),
          color: const Color(0xFFEDE7F6),
          iconColor: const Color(0xFF7B1FA2),
        ),
        const SizedBox(width: 12),
        _buildStatCard(
          icon: Icons.verified_outlined,
          label: 'Status',
          valueBuilder: () => Text(
            _isActive ? 'Active' : 'Retired',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _isActive ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
            ),
          ),
          color: _isActive ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
          iconColor: _isActive ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required Widget Function() valueBuilder,
    required Color color,
    required Color iconColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: iconColor, size: 17),
            ),
            const SizedBox(height: 10),
            valueBuilder(),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF9E9E9E))),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: Color(0xFF9E9E9E),
      ),
    );
  }

  Widget _buildPersonalCard() {
    return _fieldsCard([
      _buildField(
        controller: _nameController,
        label: 'Full Name',
        hint: 'Enter pilot name',
        icon: Icons.person_outline_rounded,
        isFirst: true,
      ),
      _buildField(
        controller: _emailController,
        label: 'Email Address',
        hint: 'Enter email',
        icon: Icons.mail_outline_rounded,
        keyboardType: TextInputType.emailAddress,
      ),
      _buildField(
        controller: _phoneController,
        label: 'Phone Number',
        hint: 'Enter phone',
        icon: Icons.phone_outlined,
        keyboardType: TextInputType.phone,
        isLast: true,
      ),
    ]);
  }

  Widget _buildCredentialsCard() {
    return _fieldsCard([
      _buildField(
        controller: _licenseController,
        label: 'License Number',
        hint: 'e.g. PPL-123456',
        icon: Icons.badge_outlined,
        isFirst: true,
      ),
      _buildField(
        controller: _experienceController,
        label: 'Years of Experience',
        hint: 'e.g. 5',
        icon: Icons.flight_takeoff_rounded,
        keyboardType: TextInputType.number,
        isLast: true,
      ),
    ]);
  }

  Widget _fieldsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, isFirst ? 16 : 10, 16, isLast ? 16 : 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _accentDark, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF9E9E9E),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    TextField(
                      controller: controller,
                      keyboardType: keyboardType,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF0D1B2A),
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: hint,
                        hintStyle: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 14),
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 68, endIndent: 16, color: Color(0xFFF0F0F0)),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _updatePilot,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accentDark,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _accentDark.withOpacity(0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.save_outlined, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Save Changes',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildRetireButton() {
    final isRetire = _isActive;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: _toggleRetire,
        style: OutlinedButton.styleFrom(
          foregroundColor: isRetire ? const Color(0xFFE65100) : const Color(0xFF2E7D32),
          side: BorderSide(
            color: isRetire
                ? const Color(0xFFE65100).withOpacity(0.4)
                : const Color(0xFF2E7D32).withOpacity(0.4),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isRetire ? Icons.flight_land_rounded : Icons.flight_takeoff_rounded,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              isRetire ? 'Retire Pilot' : 'Reactivate Pilot',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.3),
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
    _fadeController.dispose();
    super.dispose();
  }
}