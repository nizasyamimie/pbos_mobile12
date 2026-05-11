import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/pilot_service.dart';

class AddPilotScreen extends StatefulWidget {
  const AddPilotScreen({Key? key}) : super(key: key);

  @override
  State<AddPilotScreen> createState() => _AddPilotScreenState();
}

class _AddPilotScreenState extends State<AddPilotScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseController = TextEditingController();
  final _experienceController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final PilotService _pilotService = PilotService();

  // Design tokens
  static const Color _bg = Color(0xFF080C14);
  static const Color _surface = Color(0xFF0F1624);
  static const Color _surfaceAlt = Color(0xFF141B2D);
  static const Color _gold = Color(0xFFD4A843);
  static const Color _goldLight = Color(0xFFE8C56A);
  static const Color _border = Color(0xFF1E2D47);
  static const Color _textPrimary = Color(0xFFE8EDF5);
  static const Color _textSecondary = Color(0xFF6B7FA3);
  static const Color _error = Color(0xFFE05C5C);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _licenseController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: Stack(
          children: [
            // Background grid pattern
            Positioned.fill(child: _buildBackgroundGrid()),
            // Gold top glow
            Positioned(
              top: -80,
              left: -60,
              right: -60,
              child: Container(
                height: 260,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      _gold.withOpacity(0.08),
                      Colors.transparent,
                    ],
                    radius: 0.8,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    children: [
                      _buildHeader(context),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionLabel('PERSONAL DETAILS'),
                                const SizedBox(height: 12),
                                _buildField(
                                  controller: _nameController,
                                  label: 'Full Name',
                                  hint: 'Enter pilot\'s full name',
                                  icon: Icons.person_outline_rounded,
                                  validator: (v) =>
                                      v?.isEmpty ?? true ? 'Required' : null,
                                ),
                                const SizedBox(height: 14),
                                _buildField(
                                  controller: _emailController,
                                  label: 'Email Address',
                                  hint: 'pilot@airline.com',
                                  icon: Icons.alternate_email_rounded,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (v) =>
                                      v?.isEmpty ?? true ? 'Required' : null,
                                ),
                                const SizedBox(height: 14),
                                _buildField(
                                  controller: _phoneController,
                                  label: 'Phone Number',
                                  hint: '+1 (555) 000-0000',
                                  icon: Icons.phone_outlined,
                                  keyboardType: TextInputType.phone,
                                  validator: (v) =>
                                      v?.isEmpty ?? true ? 'Required' : null,
                                ),
                                const SizedBox(height: 14),
                                _buildPasswordField(),
                                const SizedBox(height: 28),
                                _buildDivider(),
                                const SizedBox(height: 24),
                                _buildSectionLabel('CREDENTIALS'),
                                const SizedBox(height: 12),
                                _buildField(
                                  controller: _licenseController,
                                  label: 'License Number',
                                  hint: 'e.g. ATP-123456',
                                  icon: Icons.badge_outlined,
                                ),
                                const SizedBox(height: 14),
                                _buildField(
                                  controller: _experienceController,
                                  label: 'Years of Experience',
                                  hint: 'e.g. 8',
                                  icon: Icons.flight_takeoff_rounded,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                ),
                                const SizedBox(height: 36),
                                _buildSubmitButton(),
                              ],
                            ),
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
      ),
    );
  }

  Widget _buildBackgroundGrid() {
    return CustomPaint(painter: _GridPainter());
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: _textSecondary, size: 18),
            splashRadius: 22,
          ),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NEW PILOT',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 11,
                  letterSpacing: 4,
                  color: _gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Register Pilot',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                  letterSpacing: -0.3,
                  height: 1.1,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: const Icon(Icons.flight_rounded, color: _gold, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: _gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Courier',
            fontSize: 10,
            letterSpacing: 3,
            color: _textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return _AviationTextField(
      controller: controller,
      label: label,
      hint: hint,
      icon: icon,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
    );
  }

  Widget _buildPasswordField() {
    return _AviationTextField(
      controller: _passwordController,
      label: 'Password',
      hint: 'Min. 6 characters',
      icon: Icons.lock_outline_rounded,
      obscureText: _obscurePassword,
      suffixIcon: IconButton(
        icon: Icon(
          _obscurePassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          color: _textSecondary,
          size: 18,
        ),
        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        splashRadius: 18,
      ),
      validator: (v) =>
          v == null || v.length < 6 ? 'Minimum 6 characters' : null,
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(height: 1, color: _border),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: _gold.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Container(height: 1, color: _border),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: _isLoading
              ? null
              : const LinearGradient(
                  colors: [Color(0xFFB8891F), _gold, _goldLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: _isLoading ? _surfaceAlt : null,
          boxShadow: _isLoading
              ? null
              : [
                  BoxShadow(
                    color: _gold.withOpacity(0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _isLoading ? null : _registerPilot,
            child: Center(
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _gold,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.how_to_reg_rounded,
                            color: _bg, size: 20),
                        SizedBox(width: 10),
                        Text(
                          'Register Pilot',
                          style: TextStyle(
                            color: _bg,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _registerPilot() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await _pilotService.registerPilot(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        phone: _phoneController.text.trim(),
        licenseNumber: _licenseController.text.trim().isEmpty
            ? null
            : _licenseController.text.trim(),
        experienceYears: _experienceController.text.trim().isEmpty
            ? null
            : int.tryParse(_experienceController.text.trim()),
      );

      if (!mounted) return;
      _showSuccessSnackbar();
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackbar('$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessSnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                color: Color(0xFF4CAF50), size: 18),
            SizedBox(width: 10),
            Text('Pilot registered successfully',
                style: TextStyle(color: _textPrimary)),
          ],
        ),
        backgroundColor: _surfaceAlt,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF4CAF50), width: 0.5),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: _error, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Error: $message',
                  style: const TextStyle(color: _textPrimary)),
            ),
          ],
        ),
        backgroundColor: _surfaceAlt,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: _error, width: 0.5),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Aviation-styled text field widget
// ──────────────────────────────────────────────
class _AviationTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  const _AviationTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
  });

  @override
  State<_AviationTextField> createState() => _AviationTextFieldState();
}

class _AviationTextFieldState extends State<_AviationTextField> {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  static const Color _bg = Color(0xFF080C14);
  static const Color _surface = Color(0xFF0F1624);
  static const Color _surfaceAlt = Color(0xFF141B2D);
  static const Color _gold = Color(0xFFD4A843);
  static const Color _border = Color(0xFF1E2D47);
  static const Color _textPrimary = Color(0xFFE8EDF5);
  static const Color _textSecondary = Color(0xFF6B7FA3);
  static const Color _error = Color(0xFFE05C5C);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: _focused ? _surfaceAlt : _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focused ? _gold.withOpacity(0.6) : _border,
          width: _focused ? 1.5 : 1,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: _gold.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
        validator: widget.validator,
        style: const TextStyle(
          color: _textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          hintStyle: const TextStyle(color: _textSecondary, fontSize: 14),
          labelStyle: TextStyle(
            color: _focused ? _gold : _textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 10),
            child: Icon(
              widget.icon,
              size: 18,
              color: _focused ? _gold : _textSecondary,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 44),
          suffixIcon: widget.suffixIcon,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          errorStyle: const TextStyle(
            color: _error,
            fontSize: 11,
            letterSpacing: 0.3,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Background grid painter
// ──────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1A2540).withOpacity(0.4)
      ..strokeWidth = 0.5;

    const spacing = 32.0;

    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // Dot intersections
    final dotPaint = Paint()
      ..color = const Color(0xFFD4A843).withOpacity(0.06)
      ..style = PaintingStyle.fill;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}