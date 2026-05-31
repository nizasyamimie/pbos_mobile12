import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../model/report_model.dart';

class ReportPdfService {
  Future<Uint8List> buildPilotSalaryPdf(List<PilotSalaryReport> reports) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Pilot Salary Report',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                reports.isNotEmpty
                    ? 'Month: ${reports.first.month}   Year: ${reports.first.year}'
                    : 'No report data',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 16),
              pw.Table.fromTextArray(
                border: pw.TableBorder.all(width: 0.5),
                headerStyle: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: pw.TextStyle(fontSize: 11),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue100),
                headers: ['Pilot', 'Flights', 'Salary'],
                data: reports.map((report) {
                  return [
                    report.pilotName,
                    report.totalFlights.toString(),
                    '\$${report.totalSalary.toStringAsFixed(2)}',
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                'Total pilots: ${reports.length}',
                style: pw.TextStyle(fontSize: 12),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> buildMonthlyReportPdf(MonthlyReport report) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Monthly Booking Report',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                'Month: ${report.month}   Year: ${report.year}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 20),
              pw.Bullet(
                text: 'Total bookings: ${report.totalBookings}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Bullet(
                text: 'Approved bookings: ${report.approvedBookings}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Bullet(
                text: 'Cancelled bookings: ${report.cancelledBookings}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Bullet(
                text: 'Completed flights: ${report.totalFlights}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Bullet(
                text: 'Unique customers: ${report.totalCustomers}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                'Total revenue: \$${report.totalRevenue.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 12),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }
}
