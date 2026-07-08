import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

/// Export service for generating PDF and Excel reports
class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  static const String _appName = 'Praja Agency';
  
  String _formatRupee(double amount) {
    return 'Rs. ${amount.toStringAsFixed(0)}';
  }

  final DateFormat _dateFormat = DateFormat('dd-MM-yyyy');
  final DateFormat _dateTimeFormat = DateFormat('dd-MM-yyyy HH:mm');

  /// Generate a premium corporate invoice PDF for a single ticket
  Future<String> generateTicketReceipt(Ticket ticket) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPremiumHeader(),
            pw.SizedBox(height: 30),
            _buildCustomerInfoBox(ticket),
            pw.SizedBox(height: 20),
            _buildJourneyDetailsBox(ticket),
            pw.SizedBox(height: 20),
            _buildFinancialSummaryBox(ticket),
            pw.SizedBox(height: 30),
            _buildPassengersListBox(ticket),
            pw.Spacer(),
            _buildPremiumFooter(),
          ],
        ),
      ),
    );

    return _savePdf(pdf, 'receipt_${ticket.pnrNumber}');
  }

  pw.Widget _buildPremiumHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(24),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [PdfColors.indigo900, PdfColors.indigo700],
          begin: pw.Alignment.centerLeft,
          end: pw.Alignment.centerRight,
        ),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                _appName,
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Premium Travel Services',
                style: const pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(20),
            ),
            child: pw.Text(
              'INVOICE',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildCustomerInfoBox(Ticket ticket) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Customer Details',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  ticket.customerName,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'PNR: ${ticket.pnrNumber}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Booking ID',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  ticket.bookingId.isNotEmpty ? ticket.bookingId : 'N/A',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Status: ${ticket.status.displayName}',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: ticket.status == TicketStatus.cancelled 
                        ? PdfColors.red700 
                        : PdfColors.green700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildJourneyDetailsBox(Ticket ticket) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.indigo100),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Journey Details',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.indigo900,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FROM',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      ticket.fromStation,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.indigo50,
                  borderRadius: pw.BorderRadius.circular(20),
                ),
                child: pw.Text(
                  '>>>',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.indigo700,
                  ),
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'TO',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      ticket.toStation,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Travel Date',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      _dateFormat.format(ticket.travelDate),
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Ticket Type',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      ticket.ticketType.displayName,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFinancialSummaryBox(Ticket ticket) {
    final pending = ticket.totalAmount - ticket.paidAmount;
    final isPaid = pending <= 0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: isPaid ? PdfColors.green50 : PdfColors.amber50,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(
          color: isPaid ? PdfColors.green300 : PdfColors.amber300,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Financial Summary',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: isPaid ? PdfColors.green900 : PdfColors.amber900,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildSummaryItemBox(
                  'Total Amount',
                  _formatRupee(ticket.totalAmount),
                  PdfColors.grey700,
                ),
              ),
              pw.Expanded(
                child: _buildSummaryItemBox(
                  'Amount Paid',
                  _formatRupee(ticket.paidAmount),
                  PdfColors.green700,
                ),
              ),
              pw.Expanded(
                child: _buildSummaryItemBox(
                  isPaid ? 'Balance' : 'Pending',
                  _formatRupee(pending.abs()),
                  isPaid ? PdfColors.green700 : PdfColors.red700,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Center(
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: pw.BoxDecoration(
                color: isPaid ? PdfColors.green700 : PdfColors.amber700,
                borderRadius: pw.BorderRadius.circular(20),
              ),
              child: pw.Text(
                isPaid ? 'PAID IN FULL' : 'PAYMENT PENDING',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryItemBox(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(
            fontSize: 10,
            color: PdfColors.grey600,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildPassengersListBox(Ticket ticket) {
    if (ticket.passengers.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Passengers (${ticket.passengers.length})',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          ...ticket.passengers.map((p) => pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 4),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 8,
                  height: 8,
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.indigo700,
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Text(
                  '${p.name} (${p.age} ${p.gender.displayName})',
                  style: const pw.TextStyle(fontSize: 12),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  pw.Widget _buildPremiumFooter() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Thank you for choosing $_appName',
            style: const pw.TextStyle(
              fontSize: 12,
              color: PdfColors.grey600,
            ),
          ),
          pw.Text(
            'Generated on ${_dateTimeFormat.format(DateTime.now())}',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey500,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildCustomerInfo(Ticket ticket) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Customer',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
              pw.Text(
                ticket.customerName,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'PNR Number',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
              pw.Text(
                ticket.pnrNumber,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildJourneyDetails(Ticket ticket) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'FROM',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  ticket.fromStation,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            decoration: pw.BoxDecoration(
              color: PdfColors.indigo900,
              borderRadius: pw.BorderRadius.circular(15),
            ),
            child: pw.Row(
              children: [
                pw.Text(
                  '→',
                  style: const pw.TextStyle(
                    fontSize: 14,
                    color: PdfColors.white,
                  ),
                ),
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'TO',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  ticket.toStation,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPassengersList(Ticket ticket) {
    if (ticket.passengers.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Passengers',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          ...ticket.passengers.map((p) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Row(
                  children: [
                    pw.Container(
                      width: 8,
                      height: 8,
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.indigo900,
                        shape: pw.BoxShape.circle,
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Text(
                      '${p.name} (${p.age} ${p.gender.displayName})',
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  pw.Widget _buildPaymentSummary(Ticket ticket) {
    final pending = ticket.totalAmount - ticket.paidAmount;

    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Amount'),
              pw.Text(
                '₹${ticket.totalAmount.toStringAsFixed(0)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Amount Paid'),
              pw.Text(
                '₹${ticket.paidAmount.toStringAsFixed(0)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green700,
                ),
              ),
            ],
          ),
          pw.Divider(color: PdfColors.grey300),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                pending > 0 ? 'Pending' : 'Balance',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: pending > 0 ? PdfColors.red700 : PdfColors.green700,
                ),
              ),
              pw.Text(
                '₹${pending.toStringAsFixed(0)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: pending > 0 ? PdfColors.red700 : PdfColors.green700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildStatusBadge(Ticket ticket) {
    final isPaid = ticket.paidAmount >= ticket.totalAmount;
    final statusColor = isPaid ? PdfColors.green700 : PdfColors.orange700;
    final statusText = isPaid ? 'PAID IN FULL' : 'PAYMENT PENDING';

    return pw.Center(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: pw.BoxDecoration(
          color: statusColor,
          borderRadius: pw.BorderRadius.circular(20),
        ),
        child: pw.Text(
          statusText,
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
        ),
      ),
    );
  }

  pw.Widget _buildReceiptFooter() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300),
        ),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            'Generated by $_appName',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Thank you for booking with us!',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey500,
            ),
          ),
        ],
      ),
    );
  }

  /// Export tickets to PDF
  Future<String> exportTicketsToPdf(
    List<Ticket> tickets, {
    String? title,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title ?? 'Ticket Manager Pro',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 5),
            if (startDate != null && endDate != null)
              pw.Text(
                'Report: ${_dateFormat.format(startDate)} to ${_dateFormat.format(endDate)}',
                style: const pw.TextStyle(fontSize: 12),
              ),
            pw.Text(
              'Generated: ${_dateTimeFormat.format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Divider(),
            pw.SizedBox(height: 10),
          ],
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Ticket Manager Pro',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
        build: (context) => [
          _buildTicketsTable(tickets),
          pw.SizedBox(height: 20),
          _buildSummarySection(tickets),
        ],
      ),
    );

    return _savePdf(pdf, 'tickets_report');
  }

  /// Build tickets table for PDF
  pw.Widget _buildTicketsTable(List<Ticket> tickets) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.5),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(1.5),
        4: const pw.FlexColumnWidth(2),
        5: const pw.FlexColumnWidth(2.5),
        6: const pw.FlexColumnWidth(1.5),
        7: const pw.FlexColumnWidth(1.5),
        8: const pw.FlexColumnWidth(1.5),
        9: const pw.FlexColumnWidth(1.5),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableHeader('Date'),
            _buildTableHeader('Customer'),
            _buildTableHeader('Booking ID'),
            _buildTableHeader('PNR'),
            _buildTableHeader('Route'),
            _buildTableHeader('Type'),
            _buildTableHeader('Status'),
            _buildTableHeader('Price'),
            _buildTableHeader('Paid'),
            _buildTableHeader('Profit'),
          ],
        ),
        ...tickets.map((ticket) => pw.TableRow(
              children: [
                _buildTableCell(_dateFormat.format(ticket.travelDate)),
                _buildTableCell(ticket.customerName),
                _buildTableCell(ticket.bookingId),
                _buildTableCell(ticket.pnrNumber),
                _buildTableCell('${ticket.fromStation}\n${ticket.toStation}'),
                _buildTableCell(ticket.ticketType.displayName),
                _buildTableCell(ticket.autoStatus.displayName),
                _buildTableCell('₹${ticket.totalAmount.toStringAsFixed(0)}'),
                _buildTableCell('₹${ticket.paidAmount.toStringAsFixed(0)}'),
                _buildTableCell('₹${ticket.profitAmount.toStringAsFixed(0)}'),
              ],
            )),
      ],
    );
  }

  /// Build summary section for PDF
  pw.Widget _buildSummarySection(List<Ticket> tickets) {
    double totalAmount = 0;
    double totalPaid = 0;
    double totalPending = 0;
    double totalProfit = 0;
    double totalRefund = 0;

    for (var ticket in tickets) {
      totalAmount += ticket.totalAmount;
      totalPaid += ticket.paidAmount;
      totalPending += ticket.remainingAmount;
      totalProfit += ticket.profitAmount;
      totalRefund += ticket.refundAmount;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.grey100,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Summary',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('Tickets', tickets.length.toString()),
              _buildSummaryItem('Amount', '₹${totalAmount.toStringAsFixed(0)}'),
              _buildSummaryItem('Paid', '₹${totalPaid.toStringAsFixed(0)}'),
              _buildSummaryItem('Pending', '₹${totalPending.toStringAsFixed(0)}'),
              _buildSummaryItem('Profit', '₹${totalProfit.toStringAsFixed(0)}'),
              _buildSummaryItem('Refund', '₹${totalRefund.toStringAsFixed(0)}'),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildTableCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 8),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildSummaryItem(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  /// Export tickets to Excel
  Future<String> exportTicketsToExcel(
    List<Ticket> tickets, {
    String? title,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final excel = Excel.createExcel();

    // Remove default sheet
    excel.delete('Sheet1');

    // Create tickets sheet
    final ticketsSheet = excel['Tickets'];

    // Add headers
    ticketsSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Customer Name'),
      TextCellValue('Booking ID'),
      TextCellValue('PNR'),
      TextCellValue('From'),
      TextCellValue('To'),
      TextCellValue('Time'),
      TextCellValue('Type'),
      TextCellValue('Status'),
      TextCellValue('Ticket Price'),
      TextCellValue('Paid Amount'),
      TextCellValue('Pending'),
      TextCellValue('Profit'),
      TextCellValue('Refund'),
    ]);

    // Add data
    for (var ticket in tickets) {
      ticketsSheet.appendRow([
        TextCellValue(_dateFormat.format(ticket.travelDate)),
        TextCellValue(ticket.customerName),
        TextCellValue(ticket.bookingId),
        TextCellValue(ticket.pnrNumber),
        TextCellValue(ticket.fromStation),
        TextCellValue(ticket.toStation),
        TextCellValue(ticket.travelTime),
        TextCellValue(ticket.ticketType.displayName),
        TextCellValue(ticket.autoStatus.displayName),
        IntCellValue((ticket.totalAmount * 100).toInt()),
        IntCellValue((ticket.paidAmount * 100).toInt()),
        IntCellValue((ticket.remainingAmount * 100).toInt()),
        IntCellValue((ticket.profitAmount * 100).toInt()),
        IntCellValue((ticket.refundAmount * 100).toInt()),
      ]);
    }

    // Create summary sheet
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([TextCellValue('Ticket Manager Pro - Summary')]);
    summarySheet.appendRow([]);
    
    if (startDate != null && endDate != null) {
      summarySheet.appendRow([
        TextCellValue('Period: ${_dateFormat.format(startDate)} to ${_dateFormat.format(endDate)}')
      ]);
    }
    
    summarySheet.appendRow([TextCellValue('Generated: ${_dateTimeFormat.format(DateTime.now())}')]);
    summarySheet.appendRow([]);

    // Calculate summary
    double totalAmount = 0;
    double totalPaid = 0;
    double totalPending = 0;
    double totalProfit = 0;
    double totalRefund = 0;

    for (var ticket in tickets) {
      totalAmount += ticket.totalAmount;
      totalPaid += ticket.paidAmount;
      totalPending += ticket.remainingAmount;
      totalProfit += ticket.profitAmount;
      totalRefund += ticket.refundAmount;
    }

    summarySheet.appendRow([TextCellValue('Summary')]);
    summarySheet.appendRow([TextCellValue('Total Tickets'), IntCellValue(tickets.length)]);
    summarySheet.appendRow([TextCellValue('Total Amount'), IntCellValue((totalAmount * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Total Paid'), IntCellValue((totalPaid * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Total Pending'), IntCellValue((totalPending * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Total Profit'), IntCellValue((totalProfit * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Total Refund'), IntCellValue((totalRefund * 100).toInt())]);

    return _saveExcel(excel, 'tickets_report');
  }

  /// Export customers to PDF
  Future<String> exportCustomersToPdf(List<Customer> customers) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Customer List',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              'Generated: ${_dateTimeFormat.format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Divider(),
            pw.SizedBox(height: 10),
          ],
        ),
        build: (context) => [
          _buildCustomersTable(customers),
        ],
      ),
    );

    return _savePdf(pdf, 'customers_report');
  }

  /// Build customers table for PDF
  pw.Widget _buildCustomersTable(List<Customer> customers) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(2),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(2),
        4: const pw.FlexColumnWidth(2),
        5: const pw.FlexColumnWidth(2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableHeader('Name'),
            _buildTableHeader('Phone'),
            _buildTableHeader('Total Paid'),
            _buildTableHeader('Total Pending'),
            _buildTableHeader('Total Refund'),
            _buildTableHeader('Created'),
          ],
        ),
        ...customers.map((customer) => pw.TableRow(
              children: [
                _buildTableCell(customer.name),
                _buildTableCell(customer.phoneNumber),
                _buildTableCell('₹${customer.totalPaid.toStringAsFixed(2)}'),
                _buildTableCell('₹${customer.totalPending.toStringAsFixed(2)}'),
                _buildTableCell('₹${customer.totalRefund.toStringAsFixed(2)}'),
                _buildTableCell(_dateFormat.format(customer.createdAt)),
              ],
            )),
      ],
    );
  }

  /// Export customers to Excel
  Future<String> exportCustomersToExcel(List<Customer> customers) async {
    final excel = Excel.createExcel();
    excel.delete('Sheet1');

    final customersSheet = excel['Customers'];

    customersSheet.appendRow([
      TextCellValue('Name'),
      TextCellValue('Phone'),
      TextCellValue('Notes'),
      TextCellValue('Total Paid'),
      TextCellValue('Total Pending'),
      TextCellValue('Total Refund'),
      TextCellValue('Created'),
    ]);

    for (var customer in customers) {
      customersSheet.appendRow([
        TextCellValue(customer.name),
        TextCellValue(customer.phoneNumber),
        TextCellValue(customer.notes),
        IntCellValue((customer.totalPaid * 100).toInt()),
        IntCellValue((customer.totalPending * 100).toInt()),
        IntCellValue((customer.totalRefund * 100).toInt()),
        TextCellValue(_dateFormat.format(customer.createdAt)),
      ]);
    }

    return _saveExcel(excel, 'customers_report');
  }

  /// Save PDF to file
  Future<String> _savePdf(pw.Document pdf, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = '${directory.path}/${fileName}_$timestamp.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());
    return filePath;
  }

  /// Save Excel to file
  Future<String> _saveExcel(Excel excel, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = '${directory.path}/${fileName}_$timestamp.xlsx';
    final file = File(filePath);
    await file.writeAsBytes(excel.encode()!);
    return filePath;
  }

  /// Share file
  Future<void> shareFile(String filePath) async {
    await Share.shareXFiles([XFile(filePath)]);
  }

  /// Export wallet transactions to PDF
  Future<String> exportWalletToPdf(
    List<WalletTransaction> transactions,
    BookingId bookingId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Wallet Statement',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              'Wallet: ${bookingId.name} (${bookingId.bookingId})',
              style: const pw.TextStyle(fontSize: 12),
            ),
            if (startDate != null && endDate != null)
              pw.Text(
                'Period: ${_dateFormat.format(startDate)} to ${_dateFormat.format(endDate)}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            pw.Text(
              'Current Balance: ₹${bookingId.balance.toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Generated: ${_dateTimeFormat.format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Divider(),
            pw.SizedBox(height: 10),
          ],
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Ticket Manager Pro',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
        build: (context) => [
          _buildWalletTransactionsTable(transactions),
          pw.SizedBox(height: 20),
          _buildWalletSummary(transactions, bookingId),
        ],
      ),
    );

    return _savePdf(pdf, 'wallet_statement_${bookingId.name}');
  }

  /// Build wallet transactions table
  pw.Widget _buildWalletTransactionsTable(List<WalletTransaction> transactions) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(2),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(2),
        4: const pw.FlexColumnWidth(2),
        5: const pw.FlexColumnWidth(3),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableHeader('Date'),
            _buildTableHeader('Type'),
            _buildTableHeader('Amount'),
            _buildTableHeader('Balance After'),
            _buildTableHeader('Reference'),
            _buildTableHeader('Description'),
          ],
        ),
        ...transactions.map((tx) => pw.TableRow(
              children: [
                _buildTableCell(_dateTimeFormat.format(tx.transactionDate)),
                _buildTableCell(tx.type.displayName),
                _buildTableCell('₹${tx.amount.toStringAsFixed(2)}'),
                _buildTableCell('₹${tx.balanceAfter.toStringAsFixed(2)}'),
                _buildTableCell(tx.reference ?? '-'),
                _buildTableCell(tx.displayDescription),
              ],
            )),
      ],
    );
  }

  /// Build wallet summary
  pw.Widget _buildWalletSummary(List<WalletTransaction> transactions, BookingId bookingId) {
    double totalCredit = 0;
    double totalDebit = 0;
    double totalRefund = 0;

    for (var tx in transactions) {
      if (tx.type == WalletTransactionType.credit) {
        totalCredit += tx.amount;
      } else if (tx.type == WalletTransactionType.debit) {
        totalDebit += tx.amount;
      } else if (tx.type == WalletTransactionType.refund) {
        totalRefund += tx.amount;
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.grey100,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Wallet Summary',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('Transactions', transactions.length.toString()),
              _buildSummaryItem('Total Credit', '₹${totalCredit.toStringAsFixed(2)}'),
              _buildSummaryItem('Total Debit', '₹${totalDebit.toStringAsFixed(2)}'),
              _buildSummaryItem('Total Refund', '₹${totalRefund.toStringAsFixed(2)}'),
              _buildSummaryItem('Current Balance', '₹${bookingId.balance.toStringAsFixed(2)}'),
            ],
          ),
        ],
      ),
    );
  }

  /// Export wallet transactions to Excel
  Future<String> exportWalletToExcel(
    List<WalletTransaction> transactions,
    BookingId bookingId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final excel = Excel.createExcel();
    excel.delete('Sheet1');

    final txSheet = excel['Transactions'];

    txSheet.appendRow([
      TextCellValue('Wallet Statement - ${bookingId.name}'),
    ]);
    txSheet.appendRow([
      TextCellValue('Wallet ID: ${bookingId.bookingId}'),
    ]);
    if (startDate != null && endDate != null) {
      txSheet.appendRow([
        TextCellValue('Period: ${_dateFormat.format(startDate)} to ${_dateFormat.format(endDate)}'),
      ]);
    }
    txSheet.appendRow([
      TextCellValue('Current Balance: ₹${bookingId.balance.toStringAsFixed(2)}'),
    ]);
    txSheet.appendRow([
      TextCellValue('Generated: ${_dateTimeFormat.format(DateTime.now())}'),
    ]);
    txSheet.appendRow([]);

    txSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Type'),
      TextCellValue('Amount'),
      TextCellValue('Balance Before'),
      TextCellValue('Balance After'),
      TextCellValue('Reference'),
      TextCellValue('Description'),
      TextCellValue('Ticket ID'),
    ]);

    for (var tx in transactions) {
      txSheet.appendRow([
        TextCellValue(_dateTimeFormat.format(tx.transactionDate)),
        TextCellValue(tx.type.displayName),
        IntCellValue((tx.amount * 100).toInt()),
        IntCellValue((tx.balanceBefore * 100).toInt()),
        IntCellValue((tx.balanceAfter * 100).toInt()),
        TextCellValue(tx.reference ?? ''),
        TextCellValue(tx.displayDescription),
        TextCellValue(tx.relatedTicketId ?? ''),
      ]);
    }

    // Summary sheet
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([TextCellValue('Summary')]);
    summarySheet.appendRow([]);

    double totalCredit = 0;
    double totalDebit = 0;
    double totalRefund = 0;

    for (var tx in transactions) {
      if (tx.type == WalletTransactionType.credit) totalCredit += tx.amount;
      else if (tx.type == WalletTransactionType.debit) totalDebit += tx.amount;
      else if (tx.type == WalletTransactionType.refund) totalRefund += tx.amount;
    }

    summarySheet.appendRow([TextCellValue('Total Transactions'), IntCellValue(transactions.length)]);
    summarySheet.appendRow([TextCellValue('Total Credit'), IntCellValue((totalCredit * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Total Debit'), IntCellValue((totalDebit * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Total Refund'), IntCellValue((totalRefund * 100).toInt())]);
    summarySheet.appendRow([TextCellValue('Current Balance'), IntCellValue((bookingId.balance * 100).toInt())]);

    return _saveExcel(excel, 'wallet_statement_${bookingId.name}');
  }
}
