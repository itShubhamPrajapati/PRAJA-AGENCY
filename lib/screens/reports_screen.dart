import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:excel/excel.dart' as excel;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../controllers/financial_dashboard_controller.dart';
import '../services/export_service.dart';
import '../services/analytics_service.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/app_design_system.dart';
import '../widgets/widgets.dart';

/// Reports screen for analytics and exports
/// Optimized version with background processing
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ExportService _exportService = ExportService();

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          // FIX 1 & 4: Use provider.tickets directly for real-time updates
          final allTickets = provider.tickets;

          // Filter tickets by date range
          final filteredTickets = allTickets.where((ticket) {
            return ticket.travelDate.isAfter(
                  _startDate.subtract(const Duration(days: 1)),
                ) &&
                ticket.travelDate.isBefore(
                  _endDate.add(const Duration(days: 1)),
                );
          }).toList();

          // FIX 2: Calculate stats with exact cancellation logic
          double totalEarning = 0.0;
          double realizedProfit = 0.0;
          double totalPending = 0.0;
          int completedTickets = 0;
          int pendingTickets = 0;
          int cancelledTicketsCount = 0;

          for (var ticket in filteredTickets) {
            bool isCancelled = ticket.status.toString().toLowerCase().contains(
              'cancel',
            );
            if (isCancelled) {
              cancelledTicketsCount++;
              double refundCust =
                  ticket.cancellationData?.refundToCustomer ?? 0.0;
              double refundIrctc =
                  ticket.cancellationData?.refundFromIRCTC ?? 0.0;
              double profit =
                  (ticket.amountPaid - refundCust) -
                  (ticket.costPrice - refundIrctc);

              if (profit > 0) {
                totalEarning += profit;
                realizedProfit += profit;
              }
            } else {
              totalEarning += ticket.amountPaid;
              if (ticket.amountPaid >= ticket.costPrice) {
                realizedProfit += (ticket.amountPaid - ticket.costPrice);
              } else {
                totalPending += (ticket.costPrice - ticket.amountPaid);
              }

              if (ticket.status == TicketStatus.completed ||
                  ticket.isFullyPaid) {
                completedTickets++;
              } else {
                pendingTickets++;
              }
            }
          }

          final analyticsData = _buildAnalyticsData(
            filteredTickets: filteredTickets,
            totalEarning: totalEarning,
            realizedProfit: realizedProfit,
            totalPending: totalPending,
            completedTickets: completedTickets,
            pendingTickets: pendingTickets,
            cancelledTicketsCount: cancelledTicketsCount,
            provider: provider,
          );

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {});
            },
            child: CustomScrollView(
              slivers: [
                _buildPremiumAppBar(),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildDateRangePicker(),
                      const SizedBox(height: 20),
                      _buildKPICards(analyticsData),
                      const SizedBox(height: 20),
                      _buildTopCustomers(analyticsData),
                      const SizedBox(height: 20),
                      _buildExportSection(filteredTickets),
                      const SizedBox(height: 32),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Map<String, dynamic> _buildAnalyticsData({
    required List<Ticket> filteredTickets,
    required double totalEarning,
    required double realizedProfit,
    required double totalPending,
    required int completedTickets,
    required int pendingTickets,
    required int cancelledTicketsCount,
    required AppProvider provider,
  }) {
    // Build top customers
    final Map<String, double> customerSpending = {};
    final Map<String, int> customerBookings = {};

    for (var ticket in filteredTickets) {
      bool isCancelled = ticket.status.toString().toLowerCase().contains(
        'cancel',
      );
      double customerSpend = 0.0;
      if (isCancelled) {
        double refundCust = ticket.cancellationData?.refundToCustomer ?? 0.0;
        double refundIrctc = ticket.cancellationData?.refundFromIRCTC ?? 0.0;
        double profit =
            (ticket.amountPaid - refundCust) - (ticket.costPrice - refundIrctc);
        if (profit > 0) customerSpend = profit;
      } else {
        customerSpend = ticket.amountPaid;
      }
      customerSpending[ticket.customerId] =
          (customerSpending[ticket.customerId] ?? 0) + customerSpend;
      customerBookings[ticket.customerId] =
          (customerBookings[ticket.customerId] ?? 0) + 1;
    }

    final sortedCustomers = customerSpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topCustomers = sortedCustomers.take(5).map((entry) {
      final customer = provider.customers
          .where((c) => c.id == entry.key)
          .firstOrNull;
      return {
        'name': customer?.name ?? 'Unknown',
        'spending': entry.value,
        'bookings': customerBookings[entry.key] ?? 0,
      };
    }).toList();

    // Build daily earnings
    final Map<String, double> dailyEarnings = {};
    for (var ticket in filteredTickets) {
      final dateKey =
          '${ticket.travelDate.year}-${ticket.travelDate.month}-${ticket.travelDate.day}';
      double profit = 0;
      if (ticket.status == TicketStatus.cancelled) {
        profit =
            (ticket.amountPaid -
                (ticket.cancellationData?.refundToCustomer ?? 0.0)) -
            (ticket.costPrice -
                (ticket.cancellationData?.refundFromIRCTC ?? 0.0));
      } else {
        profit = ticket.amountPaid - ticket.costPrice;
      }
      dailyEarnings[dateKey] = (dailyEarnings[dateKey] ?? 0) + profit;
    }

    return {
      'totalTickets': filteredTickets.length,
      'totalEarnings': totalEarning,
      'totalProfit': realizedProfit,
      'totalPending': totalPending,
      'completedTickets': completedTickets,
      'pendingTickets': pendingTickets,
      'cancelledTickets': cancelledTicketsCount,
      'topCustomers': topCustomers,
      'dailyEarnings': dailyEarnings,
    };
  }

  Widget _buildPremiumAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: const Color(0xFF0A0A0F),
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Analytics',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryColor.withValues(alpha: 0.3),
                AppTheme.secondaryColor.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white70),
          onPressed: () => setState(() {}),
        ),
      ],
    );
  }

  Widget _buildDateRangePicker() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.date_range, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Date Range',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('dd MMM').format(_startDate)} - ${DateFormat('dd MMM yyyy').format(_endDate)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today, color: Colors.white70),
            onPressed: _selectDateRange,
          ),
        ],
      ),
    );
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              surface: AppTheme.darkSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Widget _buildKPICards(Map<String, dynamic> analytics) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Tickets',
                analytics['totalTickets'].toString(),
                Icons.confirmation_number,
                AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Earnings',
                _formatCurrency((analytics['totalEarnings'] as num).toDouble()),
                Icons.account_balance_wallet,
                AppTheme.successColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Profit',
                _formatCurrency((analytics['totalProfit'] as num).toDouble()),
                Icons.trending_up,
                AppTheme.accentColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Pending',
                _formatCurrency((analytics['totalPending'] as num).toDouble()),
                Icons.pending_actions,
                AppTheme.warningColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsChart(Map<String, dynamic> analytics) {
    final dailyEarnings = analytics['dailyEarnings'] as Map<String, double>;
    if (dailyEarnings.isEmpty) {
      return _buildEmptyChart('Earnings Over Time');
    }

    final entries = dailyEarnings.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final spots = entries.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.value);
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Earnings Trend',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1000,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Colors.white10, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) => Text(
                        '₹${value.toInt()}',
                        style: TextStyle(color: Colors.white38, fontSize: 10),
                      ),
                    ),
                  ),
                  bottomTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    gradient: AppTheme.primaryGradient,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.3),
                          Colors.transparent,
                        ],
                      ),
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

  Widget _buildTicketsChart(Map<String, dynamic> analytics) {
    final completedTickets = analytics['completedTickets'] as int;
    final pendingTickets = analytics['pendingTickets'] as int;
    final cancelledTickets = analytics['cancelledTickets'] as int;
    final total = completedTickets + pendingTickets + cancelledTickets;
    if (total == 0) {
      return _buildEmptyChart('Tickets Overview');
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppDesignSystem.darkSurface,
            AppDesignSystem.darkSurfaceElevated,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLarge),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.pie_chart_outline,
                  size: 18,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Tickets Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 180,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 35,
                      sections: [
                        if (completedTickets > 0)
                          PieChartSectionData(
                            value: completedTickets.toDouble(),
                            color: AppTheme.successColor,
                            title:
                                '${((completedTickets / total) * 100).toStringAsFixed(0)}%',
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            radius: 45,
                          ),
                        if (pendingTickets > 0)
                          PieChartSectionData(
                            value: pendingTickets.toDouble(),
                            color: AppTheme.warningColor,
                            title:
                                '${((pendingTickets / total) * 100).toStringAsFixed(0)}%',
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            radius: 45,
                          ),
                        if (cancelledTickets > 0)
                          PieChartSectionData(
                            value: cancelledTickets.toDouble(),
                            color: AppTheme.errorColor,
                            title:
                                '${((cancelledTickets / total) * 100).toStringAsFixed(0)}%',
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            radius: 45,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLegendItem(
                        'Completed',
                        completedTickets,
                        AppTheme.successColor,
                      ),
                      const SizedBox(height: 12),
                      _buildLegendItem(
                        'Pending',
                        pendingTickets,
                        AppTheme.warningColor,
                      ),
                      const SizedBox(height: 12),
                      _buildLegendItem(
                        'Cancelled',
                        cancelledTickets,
                        AppTheme.errorColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, int value, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: Colors.grey[400], fontSize: 12),
              ),
              Text(
                value.toString(),
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopCustomers(Map<String, dynamic> analytics) {
    final topCustomers =
        analytics['topCustomers'] as List<Map<String, dynamic>>;
    if (topCustomers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppDesignSystem.darkSurface,
            AppDesignSystem.darkSurfaceElevated,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLarge),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.people_outline,
                  size: 18,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Top Customers',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...topCustomers.take(5).map((customer) {
            final name = customer['name'] as String;
            final spending = customer['spending'] as double;
            final bookings = customer['bookings'] as int;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primaryColor.withValues(
                      alpha: 0.2,
                    ),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '$bookings bookings',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatCurrency(spending),
                    style: const TextStyle(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildExportSection(List<Ticket> filteredTickets) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Export Data',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildExportButton(
                  'PDF',
                  Icons.picture_as_pdf,
                  () => _exportFilteredData('pdf', filteredTickets),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildExportButton(
                  'Excel',
                  Icons.table_chart,
                  () => _exportFilteredData('excel', filteredTickets),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _exportFilteredData(
    String format,
    List<Ticket> filteredTickets,
  ) async {
    if (filteredTickets.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No tickets in selected date range'),
            backgroundColor: AppTheme.warningColor,
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exporting ${filteredTickets.length} tickets...'),
          backgroundColor: AppTheme.primaryColor,
        ),
      );
    }

    try {
      if (format == 'excel') {
        final excelFile = excel.Excel.createExcel();
        final sheet = excelFile['Tickets'];

        sheet.appendRow([
          excel.TextCellValue('Date'),
          excel.TextCellValue('PNR'),
          excel.TextCellValue('Customer'),
          excel.TextCellValue('Route'),
          excel.TextCellValue('Status'),
          excel.TextCellValue('Cost Price'),
          excel.TextCellValue('Amount Paid'),
          excel.TextCellValue('Refund To Customer'),
          excel.TextCellValue('Refund From IRCTC'),
          excel.TextCellValue('Net Profit'),
        ]);

        for (final ticket in filteredTickets) {
          double netProfit = 0;
          double refundToCustomer = 0;
          double refundFromIRCTC = 0;

          if (ticket.status == TicketStatus.cancelled) {
            refundToCustomer = ticket.cancellationData?.refundToCustomer ?? 0.0;
            refundFromIRCTC = ticket.cancellationData?.refundFromIRCTC ?? 0.0;
            final netRevenue = ticket.amountPaid - refundToCustomer;
            final netCost = ticket.costPrice - refundFromIRCTC;
            netProfit = netRevenue - netCost;
          } else {
            netProfit = ticket.amountPaid - ticket.costPrice;
          }

          sheet.appendRow([
            excel.TextCellValue(
              DateFormat('dd-MM-yyyy').format(ticket.travelDate),
            ),
            excel.TextCellValue(ticket.pnrNumber),
            excel.TextCellValue(ticket.customerName),
            excel.TextCellValue('${ticket.fromStation} → ${ticket.toStation}'),
            excel.TextCellValue(ticket.status.displayName),
            excel.IntCellValue(ticket.costPrice.toInt()),
            excel.IntCellValue(ticket.amountPaid.toInt()),
            excel.IntCellValue(refundToCustomer.toInt()),
            excel.IntCellValue(refundFromIRCTC.toInt()),
            excel.IntCellValue(netProfit.toInt()),
          ]);
        }

        final fileBytes = excelFile.encode();
        if (fileBytes != null) {
          final directory = await getApplicationDocumentsDirectory();
          final file = File(
            '${directory.path}/tickets_export_${DateTime.now().millisecondsSinceEpoch}.xlsx',
          );
          await file.writeAsBytes(fileBytes);

          if (mounted) {
            await Share.shareXFiles([XFile(file.path)], text: 'Tickets Export');
          }
        }
      } else {
        // PDF export - Enterprise Professional
        final pdf = pw.Document();

        // Calculate summary metrics
        final bookedTickets = filteredTickets
            .where((t) => !t.status.toString().toLowerCase().contains('cancel'))
            .length;
        final cancelledTickets = filteredTickets
            .where((t) => t.status.toString().toLowerCase().contains('cancel'))
            .length;
        double totalRevenue = 0;
        double totalNetProfit = 0;

        for (final t in filteredTickets) {
          bool isCancelled = t.status.toString().toLowerCase().contains(
            'cancel',
          );
          double refundToCust = isCancelled
              ? (t.cancellationData?.refundToCustomer ?? 0.0)
              : 0.0;
          double refundFromIRCTC = isCancelled
              ? (t.cancellationData?.refundFromIRCTC ?? 0.0)
              : 0.0;
          double netRevenue = t.amountPaid - refundToCust;
          double netCost = t.costPrice - refundFromIRCTC;
          double profit = netRevenue - netCost;
          totalRevenue += netRevenue;
          totalNetProfit += profit;
        }

        final dateFormat = DateFormat('dd MMM yyyy');
        final currencyFormat = NumberFormat.currency(
          locale: 'en_IN',
          symbol: 'Rs.',
          decimalDigits: 0,
        );

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(32),
            header: (context) => pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 16),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Praja Agency',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo900,
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Financial Report',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Period: ${dateFormat.format(_startDate)} to ${dateFormat.format(_endDate)}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            footer: (context) => pw.Container(
              padding: const pw.EdgeInsets.only(top: 8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Generated by Praja Agency System on ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}',
                    style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                  ),
                ],
              ),
            ),
            build: (pw.Context context) => [
              // Executive Summary Section
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 24),
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Executive Summary',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.indigo900,
                      ),
                    ),
                    pw.SizedBox(height: 16),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                      children: [
                        _buildSummaryCard(
                          'Total Revenue',
                          currencyFormat.format(totalRevenue),
                          PdfColors.green700,
                        ),
                        _buildSummaryCard(
                          'Net Profit',
                          currencyFormat.format(totalNetProfit),
                          PdfColors.blue700,
                        ),
                        _buildSummaryCard(
                          'Booked Tickets',
                          '$bookedTickets',
                          PdfColors.teal700,
                        ),
                        _buildSummaryCard(
                          'Cancelled',
                          '$cancelledTickets',
                          PdfColors.orange700,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Data Table
              pw.Text(
                'Ticket Details',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo900,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.indigo900,
                ),
                cellStyle: const pw.TextStyle(fontSize: 9),
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.centerLeft,
                  4: pw.Alignment.centerRight,
                  5: pw.Alignment.centerRight,
                },
                cellHeight: 28,
                headers: [
                  'Date',
                  'PNR',
                  'Route',
                  'Status',
                  'Amount Paid',
                  'Net Profit',
                ],
                data: filteredTickets.asMap().entries.map((entry) {
                  final t = entry.value;
                  bool isCancelled = t.status.toString().toLowerCase().contains(
                    'cancel',
                  );
                  double refundToCust = isCancelled
                      ? (t.cancellationData?.refundToCustomer ?? 0.0)
                      : 0.0;
                  double refundFromIRCTC = isCancelled
                      ? (t.cancellationData?.refundFromIRCTC ?? 0.0)
                      : 0.0;
                  double netRevenue = t.amountPaid - refundToCust;
                  double netCost = t.costPrice - refundFromIRCTC;
                  double profit = netRevenue - netCost;
                  return [
                    t.travelDate.toIso8601String().split('T')[0],
                    t.pnrNumber,
                    "${t.fromStation} → ${t.toStation}",
                    isCancelled ? "Cancelled" : "Booked",
                    currencyFormat.format(netRevenue),
                    currencyFormat.format(profit),
                  ];
                }).toList(),
              ),
            ],
          ),
        );

        final directory = await getTemporaryDirectory();
        final path =
            "${directory.path}/Praja_Report_${DateTime.now().millisecondsSinceEpoch}.pdf";
        final file = File(path);
        await file.writeAsBytes(await pdf.save());
        await Share.shareXFiles([
          XFile(path),
        ], text: 'Praja Agency Financial Report (PDF)');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Widget _buildExportButton(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(amount);
  }

  Widget _buildEmptyChart(String title) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 40),
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.insert_chart_outlined,
                  color: Colors.white24,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  'No data available',
                  style: TextStyle(color: Colors.white38),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryCard(String label, String value, PdfColor color) {
    return pw.Container(
      width: 120,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: color, width: 1.5),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
