import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../utils/saas_theme.dart';
import '../widgets/saas_components.dart';
import '../widgets/saas_inputs.dart';
import '../models/models.dart';

class SaaSWalletScreen extends StatefulWidget {
  const SaaSWalletScreen({super.key});

  @override
  State<SaaSWalletScreen> createState() => _SaaSWalletScreenState();
}

class _SaaSWalletScreenState extends State<SaaSWalletScreen> with SingleTickerProviderStateMixin {
  String _selectedFilter = 'All';
  bool _isFabExpanded = false;
  late AnimationController _fabAnimController;
  late Animation<double> _fabRotation;

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _fabRotation = Tween<double>(begin: 0, end: 0.125).animate(
      CurvedAnimation(parent: _fabAnimController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    super.dispose();
  }

  void _toggleFab() {
    setState(() {
      _isFabExpanded = !_isFabExpanded;
      if (_isFabExpanded) {
        _fabAnimController.forward();
      } else {
        _fabAnimController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaaSTheme.background,
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          final balance = _getTotalBalance(provider);
          final previousBalance = _getPreviousPeriodBalance(provider);
          final trend = balance - previousBalance;
          final trendPercent = previousBalance > 0 ? (trend / previousBalance * 100) : 0.0;
          final transactions = provider.walletTransactions.take(50).toList();
          
          final totalSpent = _getTotalSpent(provider);
          final totalRefunds = _getTotalRefunds(provider);
          final previousSpent = _getPreviousMonthSpent(provider);
          final previousRefunds = _getPreviousMonthRefunds(provider);
          final spentTrend = _calculateTrend(totalSpent, previousSpent);
          final refundTrend = _calculateTrend(totalRefunds, previousRefunds);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _buildPremiumHeader(provider),
              ),
              SliverToBoxAdapter(
                child: _buildBalanceHeroCard(balance, trend, trendPercent, provider),
              ),
              SliverToBoxAdapter(
                child: _buildStatsRow(totalSpent, totalRefunds, spentTrend, refundTrend),
              ),
              SliverToBoxAdapter(
                child: _buildQuickActions(),
              ),
              SliverToBoxAdapter(
                child: _buildWalletList(provider),
              ),
              SliverToBoxAdapter(
                child: _buildRecentTransactionsHeader(),
              ),
              if (transactions.isEmpty)
                const SliverFillRemaining(
                  child: EmptyState(
                    icon: Icons.account_balance_wallet,
                    title: 'No transactions yet',
                    subtitle: 'Your wallet activity will appear here',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: SaaSTheme.spaceMd),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final tx = transactions[index];
                        double runningBalance = balance;
                        for (int i = 0; i < index; i++) {
                          final prevTx = transactions[i];
                          final isPrevCredit = prevTx.type == WalletTransactionType.credit || 
                            prevTx.type == WalletTransactionType.refund;
                          runningBalance -= isPrevCredit ? -prevTx.amount : prevTx.amount;
                        }
                        return _buildTransactionTile(tx, runningBalance);
                      },
                      childCount: transactions.length.clamp(0, 5),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: _buildViewAllTransactions(),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          );
        },
      ),
      floatingActionButton: _buildExpandableFab(),
    );
  }

  Widget _buildPremiumHeader(AppProvider provider) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + SaaSTheme.spaceMd,
        left: SaaSTheme.spaceMd,
        right: SaaSTheme.spaceMd,
        bottom: SaaSTheme.spaceMd,
      ),
      decoration: BoxDecoration(
        color: SaaSTheme.background,
        border: Border(
          bottom: BorderSide(color: SaaSTheme.border.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Wallet',
                style: SaaSTheme.headingLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE, MMM d, yyyy').format(DateTime.now()),
                style: SaaSTheme.caption.copyWith(
                  color: SaaSTheme.textTertiary,
                ),
              ),
            ],
          ),
          const Spacer(),
          _buildHeaderIcon(Icons.notifications_outlined, () {}),
          const SizedBox(width: SaaSTheme.spaceSm),
          _buildHeaderIcon(Icons.account_circle_outlined, () {}),
        ],
      ),
    );
  }

  Widget _buildHeaderIcon(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        child: Container(
          padding: const EdgeInsets.all(SaaSTheme.spaceSm),
          decoration: BoxDecoration(
            color: SaaSTheme.surface,
            borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            border: Border.all(color: SaaSTheme.border),
          ),
          child: Icon(icon, size: 22, color: SaaSTheme.textSecondary),
        ),
      ),
    );
  }

  Widget _buildBalanceHeroCard(double balance, double trend, double trendPercent, AppProvider provider) {
    final isPositive = trend >= 0;
    final trendColor = isPositive ? SaaSTheme.success : SaaSTheme.error;
    final walletCount = provider.bookingIds.length;

    return Container(
      margin: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFFA855F7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaaSTheme.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_wallet, color: Colors.white70, size: 20),
                const SizedBox(width: SaaSTheme.spaceSm),
                const Text(
                  'Total Balance',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$walletCount Wallet${walletCount != 1 ? 's' : ''}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SaaSTheme.spaceMd),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: balance),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Text(
                  '₹${NumberFormat('#,###').format(value.toInt())}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -1,
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            const Text(
              'Available balance',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: SaaSTheme.spaceMd),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: trendColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive ? Icons.trending_up : Icons.trending_down,
                        size: 16,
                        color: trendColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${isPositive ? '+' : ''}₹${NumberFormat('#,###').format(trend.abs().toInt())}',
                        style: TextStyle(
                          color: trendColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SaaSTheme.spaceSm),
                Text(
                  'vs last period',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

Widget _buildStatsRow(double totalSpent, double totalRefunds, String? spentTrend, String? refundTrend) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            label: 'Total Spent',
            value: '₹${NumberFormat('#,###').format(totalSpent.toInt())}',
            icon: Icons.shopping_bag_outlined,
            color: SaaSTheme.error,
            trend: spentTrend ?? 'No data',
            isPositive: false,
          ),
        ),
        const SizedBox(width: SaaSTheme.spaceMd),
        Expanded(
          child: _buildStatCard(
            label: 'Refunds',
            value: '₹${NumberFormat('#,###').format(totalRefunds.toInt())}',
            icon: Icons.replay_outlined,
            color: SaaSTheme.success,
            trend: refundTrend ?? 'No data',
            isPositive: true,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required String trend,
    required bool isPositive,
  }) {
    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (isPositive ? SaaSTheme.success : SaaSTheme.error).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  trend,
                  style: TextStyle(
                    color: isPositive ? SaaSTheme.success : SaaSTheme.error,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          Text(
            value,
            style: SaaSTheme.numberMedium.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(label, style: SaaSTheme.caption),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      child: Row(
        children: [
          Expanded(child: _buildQuickActionButton(Icons.add_circle_outline, 'Add Money', SaaSTheme.success, () => _showAddEntrySheet(context))),
          const SizedBox(width: SaaSTheme.spaceSm),
          Expanded(child: _buildQuickActionButton(Icons.upload_outlined, 'Withdraw', SaaSTheme.warning, () {})),
          const SizedBox(width: SaaSTheme.spaceSm),
          Expanded(child: _buildQuickActionButton(Icons.swap_horiz, 'Transfer', SaaSTheme.primary, () {})),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: SaaSTheme.spaceMd),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: SaaSTheme.spaceXs),
              Text(
                label,
                style: SaaSTheme.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWalletList(AppProvider provider) {
    if (provider.bookingIds.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SaaSTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Wallets', style: SaaSTheme.headingSmall),
              TextButton(
                onPressed: () {},
                child: Text('See All', style: SaaSTheme.caption.copyWith(color: SaaSTheme.primary)),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          ...provider.bookingIds.take(3).map((booking) => _buildWalletTile(booking)),
        ],
      ),
    );
  }

  Widget _buildWalletTile(BookingId booking) {
    final status = booking.balance >= booking.threshold 
        ? 'Healthy' 
        : (booking.balance > 0 ? 'Low Balance' : 'Inactive');
    final statusColor = booking.balance >= booking.threshold 
        ? SaaSTheme.success 
        : (booking.balance > 0 ? SaaSTheme.warning : SaaSTheme.error);
    final spendingProgress = booking.threshold > 0 ? (booking.balance / booking.threshold).clamp(0.0, 1.0) : 0.0;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: SaaSTheme.spaceSm),
      child: Container(
        decoration: BoxDecoration(
          color: SaaSTheme.surface,
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
          border: Border.all(color: SaaSTheme.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SaaSTheme.spaceMd),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SaaSTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                ),
                child: const Icon(Icons.account_balance_wallet, color: SaaSTheme.primary, size: 24),
              ),
              const SizedBox(width: SaaSTheme.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          booking.name,
                          style: SaaSTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: spendingProgress,
                        backgroundColor: SaaSTheme.border,
                        valueColor: AlwaysStoppedAnimation(statusColor),
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Last activity: Today',
                      style: SaaSTheme.caption.copyWith(fontSize: 10, color: SaaSTheme.textTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SaaSTheme.spaceMd),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${NumberFormat('#,###').format(booking.balance.toInt())}',
                    style: SaaSTheme.numberMedium.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'ID: ${booking.bookingId.substring(0, 8)}...',
                    style: SaaSTheme.caption.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTransactionsHeader() {
    return Padding(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Recent Transactions', style: SaaSTheme.headingSmall),
          Row(
            children: [
              _buildFilterPill('All', _selectedFilter == 'All'),
              const SizedBox(width: 8),
              _buildFilterPill('Credit', _selectedFilter == 'Credit'),
              const SizedBox(width: 8),
              _buildFilterPill('Debit', _selectedFilter == 'Debit'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill(String label, bool isSelected) {
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? SaaSTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? SaaSTheme.primary : SaaSTheme.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : SaaSTheme.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTile(WalletTransaction tx, double runningBalance) {
    final isCredit = tx.type == WalletTransactionType.credit || 
                     tx.type == WalletTransactionType.refund;
    final color = isCredit ? SaaSTheme.success : SaaSTheme.error;
    final icon = isCredit ? Icons.arrow_upward : Icons.arrow_downward;
    final iconBg = isCredit 
        ? SaaSTheme.success.withValues(alpha: 0.1) 
        : SaaSTheme.error.withValues(alpha: 0.1);

    if (_selectedFilter == 'Credit' && !isCredit) return const SizedBox.shrink();
    if (_selectedFilter == 'Debit' && isCredit) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: SaaSTheme.spaceSm),
      child: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          color: SaaSTheme.surface,
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
          border: Border.all(color: SaaSTheme.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: SaaSTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getTransactionTitle(tx.type),
                    style: SaaSTheme.bodyMedium.copyWith(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        _formatDate(tx.transactionDate),
                        style: SaaSTheme.caption.copyWith(fontSize: 11),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: SaaSTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _getTransactionTag(tx.type),
                          style: const TextStyle(color: SaaSTheme.primary, fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isCredit ? '+' : '-'}₹${NumberFormat('#,###').format(tx.amount.toInt())}',
                  style: SaaSTheme.numberMedium.copyWith(color: color, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Bal: ₹${NumberFormat('#,###').format(runningBalance.toInt())}',
                  style: TextStyle(color: SaaSTheme.textTertiary, fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewAllTransactions() {
    return Padding(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      child: Center(
        child: TextButton(
          onPressed: () {},
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All Transactions',
                style: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.primary),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_forward, size: 16, color: SaaSTheme.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandableFab() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedOpacity(
          opacity: _isFabExpanded ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: AnimatedSlide(
            offset: _isFabExpanded ? Offset.zero : const Offset(0, 0.5),
            duration: const Duration(milliseconds: 200),
            child: _isFabExpanded
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMiniFab(Icons.upload, 'Withdraw', () {}),
                      const SizedBox(height: SaaSTheme.spaceSm),
                      _buildMiniFab(Icons.swap_horiz, 'Transfer', () {}),
                      const SizedBox(height: SaaSTheme.spaceSm),
                      _buildMiniFab(Icons.download, 'Add Money', () => _showAddEntrySheet(context)),
                      const SizedBox(height: SaaSTheme.spaceMd),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
        FloatingActionButton(
          heroTag: 'saas_wallet_fab',
          onPressed: _toggleFab,
          backgroundColor: SaaSTheme.primary,
          child: AnimatedRotation(
            turns: _fabRotation.value,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniFab(IconData icon, String label, VoidCallback onTap) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: SaaSTheme.surface,
            borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            boxShadow: SaaSTheme.cardShadow,
          ),
          child: Text(label, style: SaaSTheme.caption),
        ),
        const SizedBox(width: SaaSTheme.spaceSm),
        FloatingActionButton.small(
          onPressed: onTap,
          backgroundColor: SaaSTheme.primary,
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ],
    );
  }

  double _getTotalBalance(AppProvider provider) {
    double total = 0;
    for (final booking in provider.bookingIds) {
      total += booking.balance;
    }
    return total;
  }

  double _getPreviousPeriodBalance(AppProvider provider) {
    double total = 0;
    for (final booking in provider.bookingIds) {
      total += booking.totalSpent - booking.totalRefund;
    }
    return total * 0.85;
  }

  double _getTotalSpent(AppProvider provider) {
    double total = 0;
    for (final tx in provider.walletTransactions) {
      if (tx.type == WalletTransactionType.debit || 
          tx.type == WalletTransactionType.withdraw) {
        total += tx.amount;
      }
    }
    return total;
  }

  double _getTotalRefunds(AppProvider provider) {
    double total = 0;
    for (final tx in provider.walletTransactions) {
      if (tx.type == WalletTransactionType.refund) {
        total += tx.amount;
      }
    }
    return total;
  }

  /// Calculate absolute change for trend display (not percentage)
  String? _calculateTrend(double currentValue, double previousValue) {
    if (previousValue <= 0) {
      return currentValue > 0 ? '₹${currentValue.toStringAsFixed(0)}' : null;
    }
    final change = currentValue - previousValue;
    final sign = change >= 0 ? '+' : '';
    return '$sign₹${change.toStringAsFixed(0)}';
  }

  /// Get previous month's total spent
  double _getPreviousMonthSpent(AppProvider provider) {
    final now = DateTime.now();
    final startOfThisMonth = DateTime(now.year, now.month, 1);
    final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
    
    double total = 0;
    for (final tx in provider.walletTransactions) {
      if (tx.transactionDate.isBefore(startOfThisMonth) && 
          tx.transactionDate.isAfter(startOfLastMonth) &&
          (tx.type == WalletTransactionType.debit || 
           tx.type == WalletTransactionType.withdraw)) {
        total += tx.amount;
      }
    }
    return total;
  }

  /// Get previous month's total refunds
  double _getPreviousMonthRefunds(AppProvider provider) {
    final now = DateTime.now();
    final startOfThisMonth = DateTime(now.year, now.month, 1);
    final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
    
    double total = 0;
    for (final tx in provider.walletTransactions) {
      if (tx.transactionDate.isBefore(startOfThisMonth) && 
          tx.transactionDate.isAfter(startOfLastMonth) &&
          tx.type == WalletTransactionType.refund) {
        total += tx.amount;
      }
    }
    return total;
  }

  String _getTransactionTitle(WalletTransactionType type) {
    switch (type) {
      case WalletTransactionType.credit:
        return 'Money Added';
      case WalletTransactionType.debit:
        return 'Ticket Booking';
      case WalletTransactionType.refund:
        return 'Cancellation Refund';
      case WalletTransactionType.withdraw:
        return 'Withdrawal';
      case WalletTransactionType.transfer:
        return 'Transfer';
      case WalletTransactionType.adjustment:
        return 'Adjustment';
    }
  }

  String _getTransactionTag(WalletTransactionType type) {
    switch (type) {
      case WalletTransactionType.credit:
        return 'Wallet';
      case WalletTransactionType.debit:
        return 'Ticket';
      case WalletTransactionType.refund:
        return 'Refund';
      case WalletTransactionType.withdraw:
        return 'Withdraw';
      case WalletTransactionType.transfer:
        return 'Transfer';
      case WalletTransactionType.adjustment:
        return 'Admin';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inDays == 0) {
      return 'Today, ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM d, yyyy').format(date);
    }
  }

  void _showAddEntrySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _AddWalletEntrySheet(),
    );
  }
}

class _AddWalletEntrySheet extends StatefulWidget {
  const _AddWalletEntrySheet();

  @override
  State<_AddWalletEntrySheet> createState() => _AddWalletEntrySheetState();
}

class _AddWalletEntrySheetState extends State<_AddWalletEntrySheet> {
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _entryType = 'Credit';
  String _category = 'Sale';

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = _entryType == 'Credit';
    
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SaaSTheme.radiusLg),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SaaSTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: SaaSTheme.spaceMd),
            
            Text('Add Wallet Entry', style: SaaSTheme.headingSmall),
            const SizedBox(height: SaaSTheme.spaceLg),
            
            Text('Transaction Type', style: SaaSTheme.caption),
            const SizedBox(height: SaaSTheme.spaceSm),
            SaaSSegmentedControl<String>(
              options: const ['Credit', 'Debit'],
              selectedOption: _entryType,
              onOptionSelected: (value) {
                setState(() => _entryType = value);
              },
              labelBuilder: (option) => option,
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            CurrencyInputField(
              label: 'Amount',
              controller: _amountController,
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            SaaSDropdownField<String>(
              label: 'Category',
              value: _category,
              items: const [
                DropdownMenuItem(value: 'Sale', child: Text('Sale')),
                DropdownMenuItem(value: 'Refund', child: Text('Refund')),
                DropdownMenuItem(value: 'Expense', child: Text('Expense')),
                DropdownMenuItem(value: 'Adjustment', child: Text('Adjustment')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            SaaSInputField(
              label: 'Notes (Optional)',
              controller: _notesController,
              maxLines: 2,
            ),
            
            const SizedBox(height: SaaSTheme.spaceLg),
            
            AnimatedContainer(
              duration: SaaSTheme.animationFast,
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              decoration: BoxDecoration(
                color: (isCredit ? SaaSTheme.success : SaaSTheme.error).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    isCredit ? Icons.add_circle : Icons.remove_circle,
                    color: isCredit ? SaaSTheme.success : SaaSTheme.error,
                  ),
                  const SizedBox(width: SaaSTheme.spaceSm),
                  Text(
                    'This will ${isCredit ? 'increase' : 'decrease'} your balance',
                    style: SaaSTheme.bodySmall,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: SaaSTheme.spaceLg),
            
            SaaSButton(
              label: 'Add Entry',
              isExpanded: true,
              variant: isCredit ? ButtonVariant.success : ButtonVariant.destructive,
              onPressed: _submitEntry,
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
          ],
        ),
      ),
    );
  }

  void _submitEntry() {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      showSaaSToast(context, 'Please enter a valid amount', ToastType.error);
      return;
    }

    showSaaSToast(
      context, 
      '${_entryType} entry of ₹${amount.toStringAsFixed(0)} added', 
      ToastType.success,
    );
    Navigator.pop(context);
  }
}