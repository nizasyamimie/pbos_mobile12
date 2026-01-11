import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/report_service.dart';
import '../../../home/models/report_model.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportService _reportService = ReportService();
  DateTime _selectedMonth = DateTime.now();
  ReportType _selectedReportType = ReportType.monthlyBooking;
  bool _isLoading = false;
  dynamic _reportData;

  Future<void> _generateReport() async {
    setState(() => _isLoading = true);
    try {
      if (_selectedReportType == ReportType.pilotSalary) {
        final reports = await _reportService.generatePilotSalaryReport(
          month: _selectedMonth.month,
          year: _selectedMonth.year,
        );
        setState(() => _reportData = reports);
      } else {
        final report = await _reportService.generateMonthlyReport(
          month: _selectedMonth.month,
          year: _selectedMonth.year,
        );
        setState(() => _reportData = report);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
    );

    if (picked != null) {
      setState(() {
        _selectedMonth = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reports',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<ReportType>(
              value: _selectedReportType,
              decoration: const InputDecoration(
                labelText: 'Report Type',
                border: OutlineInputBorder(),
              ),
              items: ReportType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(_getReportTypeLabel(type)),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedReportType = value;
                    _reportData = null;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Select Month'),
              subtitle: Text(DateFormat('MMMM yyyy').format(_selectedMonth)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectMonth,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _generateReport,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Generate Report'),
            ),
            const SizedBox(height: 24),
            if (_reportData != null) _buildReportContent(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportContent() {
    if (_selectedReportType == ReportType.pilotSalary) {
      final reports = _reportData as List<PilotSalaryReport>;
      if (reports.isEmpty) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('No pilot salary data for this month'),
          ),
        );
      }

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilot Salary Report',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...reports.map((report) => ListTile(
                    title: Text(report.pilotName),
                    subtitle: Text('Flights: ${report.totalFlights}'),
                    trailing: Text(
                      'RM ${report.totalSalary.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  )),
            ],
          ),
        ),
      );
    } else {
      final report = _reportData as MonthlyReport;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Monthly Report',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildReportItem('Total Bookings', report.totalBookings.toString()),
              _buildReportItem('Approved Bookings', report.approvedBookings.toString()),
              _buildReportItem('Cancelled Bookings', report.cancelledBookings.toString()),
              _buildReportItem('Total Revenue', 'RM ${report.totalRevenue.toStringAsFixed(2)}'),
              _buildReportItem('Total Flights', report.totalFlights.toString()),
              _buildReportItem('Total Customers', report.totalCustomers.toString()),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildReportItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _getReportTypeLabel(ReportType type) {
    switch (type) {
      case ReportType.pilotSalary:
        return 'Pilot Salary Report';
      case ReportType.monthlyBooking:
        return 'Monthly Booking Report';
      case ReportType.equipmentUsage:
        return 'Equipment Usage Report';
    }
  }
}
