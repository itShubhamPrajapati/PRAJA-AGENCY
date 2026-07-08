import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/app_design_system.dart';

/// Real-time analytics dashboard widget
/// Displays live financial metrics and trends
class AnalyticsDashboard extends StatelessWidget {
  const AnalyticsDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(context),
            const SizedBox(height: 20),
            
            // Key Metrics Grid
            _buildMetricsGrid(provider),
            const SizedBox(height: 24),
            
            // Profit/Loss Summary
            _buildProfitLossSummary(provider),
            const SizedBox(height: 24),
            
            // Quick Stats
            _buildQuickStats(provider),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analytics',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppDesignSystem.darkTextPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Real-time financial overview',
              style: TextStyle(
                fontSize: 14,
                color: AppDesignSystem.darkTextSecondary,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppDesignSystem.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppDesignSystem.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Live',
                style: TextStyle(
                  color: AppDesignSystem.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsGrid(AppProvider provider) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildMetricCard(
          title: 'Total Income',
          value: '₹${_formatNumber(provider.totalIncome)}',
          icon: Icons.trending_up,
          gradient: AppDesignSystem.successGradient,
          trend: _calculateTrend(provider.todayIncome, provider.totalIncome),
        ),
        _buildMetricCard(
          title: 'Total Expenses',
          value: '₹${_formatNumber(provider.totalExpense)}',
          icon: Icons.trending_down,
          gradient: AppDesignSystem.errorGradient,
          trend: null,
        ),
        _buildMetricCard(
          title: 'Net Profit',
          value: '₹${_formatNumber(provider.netProfit)}',
          icon: Icons.account_balance_wallet,
          gradient: provider.netProfit >= 0 
              ? AppDesignSystem.profitGradient 
              : AppDesignSystem.errorGradient,
          trend: _calculateTrend(provider.todayProfit, provider.netProfit),
        ),
        _buildMetricCard(
          title: 'Pending',
          value: '₹${_formatNumber(provider.totalPendingAmount)}',
          icon: Icons.schedule,
          gradient: AppDesignSystem.warningGradient,
          trend: null,
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Gradient gradient,
    String? trend,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              if (trend != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    trend,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfitLossSummary(AppProvider provider) {
    final totalRefunds = provider.totalRefunds;
    final hasRefunds = totalRefunds > 0;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppDesignSystem.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppDesignSystem.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Financial Summary',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppDesignSystem.darkTextPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: provider.netProfit >= 0 
                      ? AppDesignSystem.success.withValues(alpha: 0.1)
                      : AppDesignSystem.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      provider.netProfit >= 0 
                          ? Icons.arrow_upward 
                          : Icons.arrow_downward,
                      size: 14,
                      color: provider.netProfit >= 0 
                          ? AppDesignSystem.success 
                          : AppDesignSystem.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      provider.netProfit >= 0 ? 'Profit' : 'Loss',
                      style: TextStyle(
                        color: provider.netProfit >= 0 
                            ? AppDesignSystem.success 
                            : AppDesignSystem.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSummaryRow(
            'Total Income',
            '₹${_formatNumber(provider.totalIncome)}',
            AppDesignSystem.success,
          ),
          _buildSummaryRow(
            'Total Expenses',
            '₹${_formatNumber(provider.totalExpense)}',
            AppDesignSystem.error,
          ),
          _buildSummaryRow(
            'Net Profit/Loss',
            '₹${_formatNumber(provider.netProfit)}',
            provider.netProfit >= 0 ? AppDesignSystem.success : AppDesignSystem.error,
            isBold: true,
          ),
          if (hasRefunds) ...[
            const Divider(height: 24),
            _buildSummaryRow(
              'Total Refunds',
              '₹${_formatNumber(totalRefunds)}',
              AppDesignSystem.warning,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppDesignSystem.darkTextSecondary,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontSize: isBold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(AppProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Stats',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppDesignSystem.darkTextPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickStatCard(
                icon: Icons.confirmation_number,
                label: 'Total Tickets',
                value: '${provider.tickets.length}',
                color: AppDesignSystem.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickStatCard(
                icon: Icons.people,
                label: 'Customers',
                value: '${provider.customers.length}',
                color: AppDesignSystem.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickStatCard(
                icon: Icons.event_available,
                label: "Today's Bookings",
                value: '${provider.todaysBookings}',
                color: AppDesignSystem.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickStatCard(
                icon: Icons.pending_actions,
                label: 'Pending Payments',
                value: '${provider.pendingPayments}',
                color: AppDesignSystem.warning,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickStatCard(
                icon: Icons.money_off,
                label: 'Pending Refunds',
                value: '${provider.pendingRefunds}',
                color: AppDesignSystem.error,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickStatCard(
                icon: Icons.trending_up,
                label: "Today's Profit",
                value: '₹${_formatNumber(provider.todayProfit)}',
                color: provider.todayProfit >= 0 ? AppDesignSystem.success : AppDesignSystem.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppDesignSystem.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.darkBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: AppDesignSystem.darkTextTertiary,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatNumber(double value) {
    if (value >= 10000000) {
      return '${(value / 10000000).toStringAsFixed(1)}Cr';
    } else if (value >= 100000) {
      return '${(value / 100000).toStringAsFixed(1)}L';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }

  String? _calculateTrend(double current, double total) {
    if (total == 0 || current == 0) return null;
    final percentage = (current / total * 100);
    return '${percentage.toStringAsFixed(1)}%';
  }
}
