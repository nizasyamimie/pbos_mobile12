import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../../../services/report_pdf_service.dart';
import '../../../services/report_service.dart';
import '../../../model/report_model.dart';
import '../logout.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportService _reportService = ReportService();
  final ReportPdfService _reportPdfService = ReportPdfService();
  DateTime _selectedMonth = DateTime.now();
  ReportType _selectedReportType = ReportType.monthlyBooking;
  bool _isLoading = false;
  bool _isExporting = false;
  dynamic _reportData;

  // ── Design tokens ──────────────────────────────────────────
  static const _indigo    = Color(0xFF1A237E);
  static const _indigoMid = Color(0xFF3949AB);
  static const _accent    = Color(0xFF3D5AFE);
  static const _bg        = Color(0xFFF5F6FA);
  static const _textDark  = Color(0xFF1A1A2E);
  static const _textGrey  = Color(0xFF9E9E9E);
  static const _textMid   = Color(0xFF757575);
  static const _border    = Color(0xFFE8EAF6);

  // ── Report type config ─────────────────────────────────────
  static const _typeConfig = {
    ReportType.monthlyBooking: (
      icon: Icons.bar_chart_rounded,
      label: 'Monthly Booking Report',
      desc: 'Revenue, bookings & flights',
    ),
    ReportType.pilotSalary: (
      icon: Icons.payments_rounded,
      label: 'Pilot Salary Report',
      desc: 'Per-pilot earnings breakdown',
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel('REPORT TYPE'),
                  const SizedBox(height: 12),
                  _buildTypeSelector(),
                  const SizedBox(height: 20),
                  _divider(),
                  const SizedBox(height: 20),
                  _sectionLabel('PERIOD'),
                  const SizedBox(height: 12),
                  _buildMonthPicker(),
                  const SizedBox(height: 28),
                  _buildGenerateButton(),
                  if (_reportData != null) ...[
                    const SizedBox(height: 16),
                    _buildExportButton(),
                    const SizedBox(height: 28),
                    _divider(),
                    const SizedBox(height: 24),
                    _buildReportContent(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── App bar ───────────────────────────────────────────────
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 90,
      pinned: true,
      elevation: 0,
      backgroundColor: _indigo,
      actions: [
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.white),
          onPressed: () => AppBarWithLogout.handleLogout(context),
        ),
      ],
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
                    'Reports',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Generate and view business reports',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65), fontSize: 13),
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

  // ── Report type selector ──────────────────────────────────
  Widget _buildTypeSelector() {
    return Column(
      children: ReportType.values.map((type) {
        final cfg      = _typeConfig[type]!;
        final selected = _selectedReportType == type;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => setState(() {
              _selectedReportType = type;
              _reportData = null;
            }),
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
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected
                          ? _accent.withOpacity(0.12)
                          : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(cfg.icon,
                        color: selected ? _accent : _textGrey, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cfg.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: selected ? _accent : _textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          cfg.desc,
                          style: const TextStyle(
                              fontSize: 12, color: _textGrey),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: selected ? _accent : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            selected ? _accent : const Color(0xFFBDBDBD),
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 13)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Month picker ──────────────────────────────────────────
  Widget _buildMonthPicker() {
    return GestureDetector(
      onTap: _selectMonth,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border, width: 1.5),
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
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.calendar_month_rounded,
                  color: _accent, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selected period',
                    style: TextStyle(fontSize: 11, color: _textGrey),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('MMMM yyyy').format(_selectedMonth),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _textDark,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFFBDBDBD), size: 18),
          ],
        ),
      ),
    );
  }

  // ── Generate button ───────────────────────────────────────
  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _generateReport,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          disabledBackgroundColor: _accent.withOpacity(0.5),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.generating_tokens_rounded, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Generate Report',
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

  Widget _buildExportButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isExporting ? null : _exportReport,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade300,
          foregroundColor: _accent,
          elevation: 0,
          side: BorderSide(color: _accent.withOpacity(0.9)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isExporting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: _accent),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.picture_as_pdf_rounded, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Export to PDF',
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

  // ── Report content ────────────────────────────────────────
  Widget _buildReportContent() {
    if (_selectedReportType == ReportType.pilotSalary) {
      return _buildPilotSalaryReport();
    } else {
      return _buildMonthlyReport();
    }
  }

  Widget _buildMonthlyReport() {
    final report = _reportData as MonthlyReport;

    final items = [
      _ReportStat(
        label: 'Total Bookings',
        value: report.totalBookings.toString(),
        icon: Icons.book_online_rounded,
        color: const Color(0xFF3D5AFE),
        bg: const Color(0xFFEEF2FF),
      ),
      _ReportStat(
        label: 'Approved',
        value: report.approvedBookings.toString(),
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF2E7D32),
        bg: const Color(0xFFE8F5E9),
      ),
      _ReportStat(
        label: 'Cancelled',
        value: report.cancelledBookings.toString(),
        icon: Icons.cancel_outlined,
        color: const Color(0xFFD32F2F),
        bg: const Color(0xFFFFEBEE),
      ),
      _ReportStat(
        label: 'Total Flights',
        value: report.totalFlights.toString(),
        icon: Icons.flight_rounded,
        color: const Color(0xFF1565C0),
        bg: const Color(0xFFE3F2FD),
      ),
      _ReportStat(
        label: 'Customers',
        value: report.totalCustomers.toString(),
        icon: Icons.people_outline_rounded,
        color: const Color(0xFFE65100),
        bg: const Color(0xFFFFF3E0),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReportHeader(
          title: 'Monthly Booking Report',
          subtitle: DateFormat('MMMM yyyy').format(_selectedMonth),
          icon: Icons.bar_chart_rounded,
        ),
        const SizedBox(height: 16),
        _buildRevenueHero(report.totalRevenue),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: items.map(_buildStatCard).toList(),
        ),
      ],
    );
  }

  Widget _buildPilotSalaryReport() {
    final reports = _reportData as List<PilotSalaryReport>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReportHeader(
          title: 'Pilot Salary Report',
          subtitle: DateFormat('MMMM yyyy').format(_selectedMonth),
          icon: Icons.payments_rounded,
        ),
        const SizedBox(height: 16),
        if (reports.isEmpty)
          _buildEmptyReport()
        else ...[
          _buildTotalPayoutHero(
              reports.fold(0.0, (sum, r) => sum + r.totalSalary)),
          const SizedBox(height: 12),
          ...reports.asMap().entries.map((e) =>
              _buildPilotSalaryCard(e.value, e.key)),
        ],
      ],
    );
  }

  // ── Report sub-widgets ────────────────────────────────────
  Widget _buildReportHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _accent, size: 22),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _textDark)),
            Text(subtitle,
                style:
                    const TextStyle(fontSize: 12, color: _textGrey)),
          ],
        ),
      ],
    );
  }

  Widget _buildRevenueHero(double revenue) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_indigo, _indigoMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _indigo.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOTAL REVENUE',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'RM ${NumberFormat('#,##0.00').format(revenue)}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('MMMM yyyy').format(_selectedMonth),
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalPayoutHero(double total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2E7D32).withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOTAL PAYOUT',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'RM ${NumberFormat('#,##0.00').format(total)}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('MMMM yyyy').format(_selectedMonth),
            style: TextStyle(
                fontSize: 12, color: Colors.white.withOpacity(0.6)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(_ReportStat stat) {
    return Container(
      padding: const EdgeInsets.all(14),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: stat.bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(stat.icon, color: stat.color, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stat.value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: stat.color,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(stat.label,
                  style: const TextStyle(
                      fontSize: 11, color: _textGrey)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPilotSalaryCard(PilotSalaryReport report, int index) {
    const avatarBgs = [
      Color(0xFFEEF2FF), Color(0xFFE8F5E9),
      Color(0xFFFFF3E0), Color(0xFFFCE4EC), Color(0xFFE3F2FD),
    ];
    const avatarFgs = [
      Color(0xFF3D5AFE), Color(0xFF2E7D32),
      Color(0xFFE65100), Color(0xFFC62828), Color(0xFF1565C0),
    ];

    final initials = report.pilotName.trim().split(' ').length >= 2
        ? '${report.pilotName.trim().split(' ').first[0]}'
            '${report.pilotName.trim().split(' ').last[0]}'
            .toUpperCase()
        : report.pilotName.isNotEmpty
            ? report.pilotName[0].toUpperCase()
            : '?';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: avatarBgs[index % avatarBgs.length],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    color: avatarFgs[index % avatarFgs.length],
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.pilotName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.flight_takeoff_rounded,
                          size: 12, color: _textGrey),
                      const SizedBox(width: 4),
                      Text(
                        '${report.totalFlights} flight${report.totalFlights == 1 ? '' : 's'}',
                        style: const TextStyle(
                            fontSize: 12, color: _textGrey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                'RM ${NumberFormat('#,##0.00').format(report.totalSalary)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyReport() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.payments_rounded,
                color: _accent, size: 28),
          ),
          const SizedBox(height: 14),
          const Text('No salary data',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _textDark)),
          const SizedBox(height: 4),
          const Text('No pilot salary data for this month',
              style: TextStyle(fontSize: 13, color: _textGrey)),
        ],
      ),
    );
  }

  // ── Logic ─────────────────────────────────────────────────
  Future<void> _generateReport() async {
    setState(() => _isLoading = true);
    try {
      if (_selectedReportType == ReportType.pilotSalary) {
        final reports = await _reportService.generatePilotSalaryReport(
          month: _selectedMonth.month,
          year:  _selectedMonth.year,
        );
        setState(() => _reportData = reports);
      } else {
        final report = await _reportService.generateMonthlyReport(
          month: _selectedMonth.month,
          year:  _selectedMonth.year,
        );
        setState(() => _reportData = report);
      }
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
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _exportReport() async {
    if (_reportData == null) return;

    setState(() => _isExporting = true);
    try {
      final pdfBytes = _selectedReportType == ReportType.pilotSalary
          ? await _reportPdfService.buildPilotSalaryPdf(
              List<PilotSalaryReport>.from(_reportData as List))
          : await _reportPdfService.buildMonthlyReportPdf(
              _reportData as MonthlyReport);

      final fileName = _selectedReportType == ReportType.pilotSalary
          ? 'pilot_salary_report_${_selectedMonth.year}_${_selectedMonth.month}.pdf'
          : 'monthly_booking_report_${_selectedMonth.year}_${_selectedMonth.month}.pdf';

      final savedPath = await _savePdfFile(pdfBytes, fileName);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_outline_rounded,
                color: Color(0xFF2E7D32), size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text('Saved PDF to: $savedPath')),
          ]),
          backgroundColor: const Color(0xFF1A1A2E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.error_outline_rounded,
                color: Color(0xFFEF5350), size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text('PDF save failed: $e')),
          ]),
          backgroundColor: const Color(0xFF1A1A2E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<String> _savePdfFile(Uint8List bytes, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> _selectMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      // ✅ Fixed: allow future months for pilot salary forecasting
      lastDate: DateTime(DateTime.now().year + 2),
      initialDatePickerMode: DatePickerMode.year,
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
    if (picked != null) setState(() => _selectedMonth = picked);
  }
}

// ── Data class for stat cards ──────────────────────────────────
class _ReportStat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  const _ReportStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });
} 