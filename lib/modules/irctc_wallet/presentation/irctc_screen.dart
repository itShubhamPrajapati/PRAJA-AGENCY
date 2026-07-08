/// Premium Banking-Style Wallet Screen
/// Modern fintech UI with Paytm/PhonePe inspired design

library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../providers/app_provider.dart';
import '../../../models/models.dart';
import '../data/irctc_model.dart';
import '../../../widgets/wallet_widgets.dart';
import '../../../services/wallet_operations_service.dart';
import '../../../services/wallet_service.dart';
import '../../../utils/formatters.dart';

/// Minimum and maximum amounts for add money
const double kMinAddAmount = 100.0;
const double kMaxAddAmount = 100000.0;
const double kMinWithdrawAmount = 100.0;
const double kMaxWithdrawAmount = 50000.0;

/// Main Wallet Home Screen - Premium Banking Design
class IRCTCWalletScreen extends StatefulWidget {
  const IRCTCWalletScreen({super.key});

  @override
  State<IRCTCWalletScreen> createState() => _IRCTCWalletScreenState();
}

class _IRCTCWalletScreenState extends State<IRCTCWalletScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all';
  bool _isLoadingTransactions = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _animationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<AppProvider>().reloadAllTransactions();
      await _loadTransactions();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    debugPrint('SCREEN: _loadTransactions called');
    setState(() => _isLoadingTransactions = true);
    try {
      final provider = context.read<AppProvider>();
      debugPrint('SCREEN: Calling reloadAllTransactions');
      await provider.reloadAllTransactions();
      debugPrint('SCREEN: reloadAllTransactions completed');
      debugPrint('SCREEN: Provider has ${provider.walletTransactions.length} transactions');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load transactions: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingTransactions = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          // Calculate totals
          final totalBalance = appProvider.bookingIds.fold(
              0.0, (sum, w) => sum + w.balance);
          final totalSpent = appProvider.bookingIds.fold(
              0.0, (sum, w) => sum + w.totalSpent);
          final totalRefund = appProvider.bookingIds.fold(
              0.0, (sum, w) => sum + w.totalRefund);
          final netProfit = totalBalance;

          // Get filtered transactions
          List<WalletTransaction> transactions = _filterTransactions(
              appProvider.walletTransactions);

          return RefreshIndicator(
            onRefresh: _loadTransactions,
            color: const Color(0xFF00D9A5),
            backgroundColor: const Color(0xFF161B22),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // App Bar
                _buildAppBar(),

                // Content
                SliverToBoxAdapter(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Header Section
                        _buildHeaderSection(),

                        const SizedBox(height: 24),

                        // 2. Main Balance Card (Hero Section)
                        _buildBalanceCard(totalBalance),

                        const SizedBox(height: 20),

                        // 3. Quick Action Buttons
                        _buildQuickActions(),

                        const SizedBox(height: 28),

                        // 4. Smart Stats Section
                        _buildSmartStats(
                            totalSpent, totalRefund, netProfit),

                        const SizedBox(height: 28),

                        // 5. Transaction History
                        _buildTransactionHistory(transactions),

                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      pinned: false,
      backgroundColor: const Color(0xFF0D1117),
      elevation: 0,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Wallet',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 28,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_outlined,
              color: Colors.white70,
              size: 22,
            ),
          ),
        ],
      ),
      titleSpacing: 20,
    );
  }

  Widget _buildHeaderSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wallet Overview',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(double balance) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1F2E), Color(0xFF252B3B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            right: -60,
            top: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF00D9A5).withOpacity(0.15),
                    Colors.transparent
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: -40,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF5B8DEF).withOpacity(0.1),
                    Colors.transparent
                  ],
                ),
              ),
            ),
          ),
          // Content
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Balance',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D9A5).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.account_balance_wallet,
                            color: Color(0xFF00D9A5),
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Available',
                            style: const TextStyle(
                              color: Color(0xFF00D9A5),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '₹',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 32,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      balance.toStringAsFixed(0),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -2,
                        height: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Available in wallet',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionButton(
              icon: Icons.add_rounded,
              label: 'Add Money',
              gradient: const [Color(0xFF00D9A5), Color(0xFF00B894)],
              onTap: () => _showAddMoneySheet(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _QuickActionButton(
              icon: Icons.remove_rounded,
              label: 'Withdraw',
              gradient: const [Color(0xFFFF6B6B), Color(0xFFFF4757)],
              onTap: () => _showWithdrawSheet(context),
            ),
          ),
          const SizedBox(width: 16),
          _QuickActionButton(
            icon: Icons.download_rounded,
            label: 'Export',
            gradient: const [Color(0xFF5B8DEF), Color(0xFF3B7AED)],
            onTap: () => _showExportOptions(context),
          ),
        ],
      ),
    );
  }

  void _showExportOptions(BuildContext context) {
    final appProvider = context.read<AppProvider>();
    if (appProvider.bookingIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No wallets available')),
      );
      return;
    }
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Export Wallet Statement',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: const Text('Export to PDF', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(ctx);
                await _exportWalletData('pdf');
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart, color: Colors.green),
              title: const Text('Export to CSV', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(ctx);
                await _exportWalletData('csv');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportWalletData(String format) async {
    final appProvider = context.read<AppProvider>();
    final bookingIds = appProvider.bookingIds;
    
    if (bookingIds.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No wallet data to export')),
        );
      }
      return;
    }
    
    try {
      // Get transactions for first wallet
      final wallet = bookingIds.first;
      final transactions = appProvider.walletTransactions
          .where((t) => t.bookingId == wallet.id)
          .toList();
      
      String? filePath;
      if (format == 'pdf') {
        filePath = await WalletOperationsService.instance.exportToPdf(
          bookingId: wallet.id,
          transactions: transactions,
          wallet: wallet,
        );
      } else {
        filePath = await WalletOperationsService.instance.exportToCsv(
          bookingId: wallet.id,
          transactions: transactions,
          wallet: wallet,
        );
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(filePath != null 
                ? 'Exported to: $filePath' 
                : 'Export failed'),
            backgroundColor: filePath != null ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildSmartStats(
      double totalSpent, double totalRefund, double netProfit) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Total Spent',
                  amount: totalSpent,
                  color: const Color(0xFFFF6B6B),
                  prefix: '₹',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.replay_rounded,
                  label: 'Total Refund',
                  amount: totalRefund,
                  color: const Color(0xFF5B8DEF),
                  prefix: '₹',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: netProfit >= 0 ? Icons.trending_up : Icons.trending_down,
                  label: 'Net Profit',
                  amount: netProfit.abs(),
                  color: netProfit >= 0
                      ? const Color(0xFF00D9A5)
                      : const Color(0xFFFF6B6B),
                  prefix: netProfit >= 0 ? '₹' : 'Loss ₹',
                  isLoss: netProfit < 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionHistory(List<WalletTransaction> transactions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Transactions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (transactions.isNotEmpty)
                TextButton(
                  onPressed: () {
                    // Navigate to full history
                  },
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      color: Color(0xFF00D9A5),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Filter chips
        _buildFilterChips(),
        const SizedBox(height: 16),
        // Transaction list
        if (_isLoadingTransactions)
          const _LoadingWidget()
        else if (transactions.isEmpty)
          _buildEmptyState()
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: transactions.length > 10 ? 10 : transactions.length,
            itemBuilder: (context, index) {
              final transaction = transactions[index];
              return _TransactionItem(
                transaction: transaction,
                onTap: () => _showTransactionDetail(context, transaction),
              );
            },
          ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _buildFilterChip('All', 'all', null),
          const SizedBox(width: 10),
          _buildFilterChip('Credit', 'credit', const Color(0xFF00D9A5)),
          const SizedBox(width: 10),
          _buildFilterChip('Debit', 'debit', const Color(0xFFFF6B6B)),
          const SizedBox(width: 10),
          _buildFilterChip('Refund', 'refund', const Color(0xFFFFBE0B)),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, Color? color) {
    final isSelected = _selectedFilter == value;
    final chipColor = color ?? const Color(0xFF00D9A5);
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? chipColor.withOpacity(0.15) : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? chipColor : Colors.white.withOpacity(0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? chipColor : Colors.white60,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 56,
              color: Colors.white.withOpacity(0.25),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No transactions yet',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your activity will appear here',
            style: TextStyle(
              color: Colors.white.withOpacity(0.35),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  List<WalletTransaction> _filterTransactions(List<WalletTransaction> transactions) {
    List<WalletTransaction> filtered = transactions;
    
    // Apply type filter
    if (_selectedFilter != 'all') {
      switch (_selectedFilter) {
        case 'credit':
          filtered = filtered.where((t) => t.type == WalletTransactionType.credit).toList();
          break;
        case 'debit':
          filtered = filtered.where((t) => t.type == WalletTransactionType.debit).toList();
          break;
        case 'refund':
          filtered = filtered.where((t) => t.type == WalletTransactionType.refund).toList();
          break;
      }
    }

    // Sort by date descending
    filtered.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return filtered;
  }

  void _showTransactionDetail(
      BuildContext context, WalletTransaction transaction) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _TransactionDetailSheet(transaction: transaction),
    );
  }

  void _showAddMoneySheet(BuildContext context) {
    final appProvider = context.read<AppProvider>();
    if (appProvider.bookingIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No wallet available')),
      );
      return;
    }
    
    // Show dialog for first wallet
    showDialog(
      context: context,
      builder: (ctx) => AddMoneyDialog(
        bookingId: appProvider.bookingIds.first.id,
        currentBalance: appProvider.bookingIds.first.balance,
      ),
    ).then((result) {
      if (result != null && result.success) {
        _loadTransactions();
      }
    });
  }

  void _showWithdrawSheet(BuildContext context) {
    final appProvider = context.read<AppProvider>();
    if (appProvider.bookingIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No wallet available')),
      );
      return;
    }
    
    // Show dialog for first wallet
    showDialog(
      context: context,
      builder: (ctx) => WithdrawDialog(
        bookingId: appProvider.bookingIds.first.id,
        currentBalance: appProvider.bookingIds.first.balance,
      ),
    ).then((result) {
      if (result != null && result.success) {
        _loadTransactions();
      }
    });
  }
}

// ============================================
// QUICK ACTION BUTTON
// ============================================
class _QuickActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: widget.gradient.first.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, color: Colors.white, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================
// STAT CARD
// ============================================
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double amount;
  final Color color;
  final String prefix;
  final bool isLoss;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
    required this.prefix,
    this.isLoss = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$prefix${CurrencyFormatter.formatCurrencyNoDecimals(amount)}',
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================
// TRANSACTION ITEM
// ============================================
class _TransactionItem extends StatelessWidget {
  final WalletTransaction transaction;
  final VoidCallback onTap;

  const _TransactionItem({
    required this.transaction,
    required this.onTap,
  });

  Color get _statusColor {
    switch (transaction.type) {
      case WalletTransactionType.credit:
        return const Color(0xFF00D9A5);
      case WalletTransactionType.debit:
      case WalletTransactionType.withdraw:
      case WalletTransactionType.transfer:
        return const Color(0xFFFF6B6B);
      case WalletTransactionType.refund:
        return const Color(0xFFFFBE0B);
      case WalletTransactionType.adjustment:
        return const Color(0xFF5B8DEF);
    }
  }

  IconData get _typeIcon {
    switch (transaction.type) {
      case WalletTransactionType.credit:
        return Icons.arrow_downward_rounded;
      case WalletTransactionType.debit:
        return Icons.arrow_upward_rounded;
      case WalletTransactionType.withdraw:
        return Icons.account_balance_rounded;
      case WalletTransactionType.transfer:
        return Icons.swap_horiz_rounded;
      case WalletTransactionType.refund:
        return Icons.replay_rounded;
      case WalletTransactionType.adjustment:
        return Icons.tune_rounded;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return 'Today';
    if (dateOnly == today.subtract(const Duration(days: 1))) return 'Yesterday';

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_typeIcon, color: _statusColor, size: 22),
              ),
              const SizedBox(width: 16),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.description ??
                          transaction.type.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(transaction.transactionDate),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              // Amount
              Text(
                '${transaction.type == WalletTransactionType.debit ? '-' : '+'}₹${transaction.amount.toStringAsFixed(0)}',
                style: TextStyle(
                  color: _statusColor,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================
// TRANSACTION DETAIL SHEET
// ============================================
class _TransactionDetailSheet extends StatelessWidget {
  final WalletTransaction transaction;

  const _TransactionDetailSheet({required this.transaction});

  Color get _statusColor {
    switch (transaction.type) {
      case WalletTransactionType.credit:
        return const Color(0xFF00D9A5);
      case WalletTransactionType.debit:
      case WalletTransactionType.withdraw:
      case WalletTransactionType.transfer:
        return const Color(0xFFFF6B6B);
      case WalletTransactionType.refund:
        return const Color(0xFFFFBE0B);
      case WalletTransactionType.adjustment:
        return const Color(0xFF5B8DEF);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade700,
                      borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 28),
          const Text('Transaction Details',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 28),
          Center(
            child: Column(
              children: [
                Text(
                  '${transaction.type == WalletTransactionType.debit ? '-' : '+'}${CurrencyFormatter.formatCurrency(transaction.amount)}',
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(transaction.type.displayName.toUpperCase(),
                      style: TextStyle(
                          color: _statusColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _DetailRow(
              'Transaction ID', '#${transaction.id.substring(0, 8).toUpperCase()}'),
          _DetailRow('Description',
              transaction.description ?? transaction.type.displayName),
          _DetailRow('Date & Time', _formatDateTime(transaction.transactionDate)),
          if (transaction.bookingId != null)
            _DetailRow('Wallet ID', transaction.bookingId!),
          if (transaction.relatedTicketId != null)
            _DetailRow('Ticket ID', transaction.relatedTicketId!),
          _DetailRow(
              'Balance Before', CurrencyFormatter.formatCurrency(transaction.balanceBefore)),
          _DetailRow(
              'Balance After', CurrencyFormatter.formatCurrency(transaction.balanceAfter)),
          if (transaction.reference != null)
            _DetailRow('Reference', transaction.reference!),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14)),
          Flexible(
              child: Text(value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

// ============================================
// ADD MONEY SHEET
// ============================================
class _AddMoneySheet extends StatefulWidget {
  const _AddMoneySheet();

  @override
  State<_AddMoneySheet> createState() => _AddMoneySheetState();
}

class _AddMoneySheetState extends State<_AddMoneySheet> {
  final TextEditingController _amountController = TextEditingController();
  int? _selectedAmount;
  String? _selectedPaymentMethod = 'upi';
  bool _isProcessing = false;

  String? _validationError;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double? get _amount => double.tryParse(_amountController.text);

  void _validateAmount() {
    final amount = _amount;
    setState(() {
      if (amount == null) {
        _validationError = 'Please enter a valid amount';
      } else if (amount < kMinAddAmount) {
        _validationError = 'Minimum amount is ₹${kMinAddAmount.toStringAsFixed(0)}';
      } else if (amount > kMaxAddAmount) {
        _validationError = 'Maximum amount is ₹${kMaxAddAmount.toStringAsFixed(0)}';
      } else {
        _validationError = null;
      }
    });
  }

  Widget _buildValidationMessage() {
    _validateAmount();
    if (_validationError == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF00D9A5).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF00D9A5).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF00D9A5), size: 18),
            const SizedBox(width: 8),
            Text(
              'Amount: ₹${_amountController.text}',
              style: const TextStyle(color: Color(0xFF00D9A5), fontSize: 14),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _validationError!,
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processAddMoney(BuildContext context) async {
    final amount = _amount;
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (amount < kMinAddAmount || amount > kMaxAddAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Amount must be between ₹${kMinAddAmount.toStringAsFixed(0)} and ₹${kMaxAddAmount.toStringAsFixed(0)}'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final appProvider = context.read<AppProvider>();
      // Use first booking ID or show error
      final selectedBookingId = appProvider.bookingIds.isNotEmpty ? appProvider.bookingIds.first : null;

      if (selectedBookingId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No wallet selected'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Use WalletService to add money
      final result = await WalletService().addMoney(
        bookingId: selectedBookingId.id,
        amount: amount,
        description: 'Added via $_selectedPaymentMethod',
        appProvider: appProvider,
      );

      if (mounted) {
        Navigator.pop(context);
        if (result.isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Successfully added ₹${amount.toStringAsFixed(2)} to wallet'),
              backgroundColor: const Color(0xFF00D9A5),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.error?.message ?? 'Failed to add money'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade700,
                      borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 28),
          const Text('Add Money',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Add money to your wallet',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _QuickAmountChip(
                  amount: 500,
                  isSelected: _selectedAmount == 500,
                  onTap: () => setState(() {
                        _selectedAmount = 500;
                        _amountController.text = '500';
                      })),
              _QuickAmountChip(
                  amount: 1000,
                  isSelected: _selectedAmount == 1000,
                  onTap: () => setState(() {
                        _selectedAmount = 1000;
                        _amountController.text = '1000';
                      })),
              _QuickAmountChip(
                  amount: 2000,
                  isSelected: _selectedAmount == 2000,
                  onTap: () => setState(() {
                        _selectedAmount = 2000;
                        _amountController.text = '2000';
                      })),
              _QuickAmountChip(
                  amount: 5000,
                  isSelected: _selectedAmount == 5000,
                  onTap: () => setState(() {
                        _selectedAmount = 5000;
                        _amountController.text = '5000';
                      })),
            ],
          ),
          const SizedBox(height: 24),
          // Payment Method Selection
          const Text('Payment Method',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Row(
            children: [
              _PaymentMethodChip(
                  icon: Icons.qr_code,
                  label: 'UPI',
                  isSelected: _selectedPaymentMethod == 'upi',
                  onTap: () => setState(() => _selectedPaymentMethod = 'upi')),
              const SizedBox(width: 12),
              _PaymentMethodChip(
                  icon: Icons.credit_card,
                  label: 'Card',
                  isSelected: _selectedPaymentMethod == 'card',
                  onTap: () => setState(() => _selectedPaymentMethod = 'card')),
              const SizedBox(width: 12),
              _PaymentMethodChip(
                  icon: Icons.account_balance,
                  label: 'Bank',
                  isSelected: _selectedPaymentMethod == 'bank',
                  onTap: () => setState(() => _selectedPaymentMethod = 'bank')),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1117),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Text('₹',
                    style: TextStyle(
                        color: Colors.white54,
                        fontSize: 24,
                        fontWeight: FontWeight.w500)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    onChanged: (_) => setState(() => _selectedAmount = null),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      hintText: 'Enter amount',
                      hintStyle: TextStyle(color: Colors.white24),
                      border: InputBorder.none,
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Validation message
          if (_amountController.text.isNotEmpty)
            _buildValidationMessage(),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : () => _processAddMoney(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00D9A5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Add Money',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  final int amount;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickAmountChip(
      {required this.amount, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF00D9A5).withOpacity(0.2)
              : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF00D9A5) : Colors.white.withOpacity(0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text('₹$amount',
            style: TextStyle(
              color: isSelected ? const Color(0xFF00D9A5) : Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            )),
      ),
    );
  }
}

class _PaymentMethodChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentMethodChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF00D9A5).withOpacity(0.2)
              : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF00D9A5) : Colors.white.withOpacity(0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? const Color(0xFF00D9A5) : Colors.white70,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF00D9A5) : Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                )),
          ],
        ),
      ),
    );
  }
}

// ============================================
// WITHDRAW SHEET
// ============================================
class _WithdrawSheet extends StatefulWidget {
  const _WithdrawSheet();

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  String? _selectedWithdrawMethod = 'bank';
  bool _isProcessing = false;
  String? _validationError;

  @override
  void dispose() {
    _amountController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  double? get _amount => double.tryParse(_amountController.text);

  void _validateAmount() {
    final amount = _amount;
    setState(() {
      if (amount == null) {
        _validationError = 'Please enter a valid amount';
      } else if (amount < kMinWithdrawAmount) {
        _validationError = 'Minimum withdrawal is ₹${kMinWithdrawAmount.toStringAsFixed(0)}';
      } else if (amount > kMaxWithdrawAmount) {
        _validationError = 'Maximum withdrawal is ₹${kMaxWithdrawAmount.toStringAsFixed(0)}';
      } else {
        _validationError = null;
      }
    });
  }

  Widget _buildValidationMessage() {
    _validateAmount();
    if (_validationError == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFF6B6B).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFF6B6B).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFFFF6B6B), size: 18),
            const SizedBox(width: 8),
            Text(
              'Withdraw: ₹${_amountController.text}',
              style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 14),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _validationError!,
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processWithdraw(BuildContext context) async {
    final amount = _amount;
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (amount < kMinWithdrawAmount || amount > kMaxWithdrawAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Amount must be between ₹${kMinWithdrawAmount.toStringAsFixed(0)} and ₹${kMaxWithdrawAmount.toStringAsFixed(0)}'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final appProvider = context.read<AppProvider>();
      final selectedBookingId = appProvider.bookingIds.isNotEmpty ? appProvider.bookingIds.first : null;

      if (selectedBookingId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No wallet selected'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Check sufficient balance
      if (!selectedBookingId.hasSufficientBalance(amount)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Insufficient balance. Available: ₹${selectedBookingId.balance.toStringAsFixed(2)}'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Use WalletService to deduct money (withdraw)
      final result = await WalletService().deductMoney(
        bookingId: selectedBookingId.id,
        amount: amount,
        description: 'Withdrawal to $_selectedWithdrawMethod: ${_destinationController.text}',
        appProvider: appProvider,
      );

      if (mounted) {
        Navigator.pop(context);
        if (result.isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Successfully withdrew ₹${amount.toStringAsFixed(2)}'),
              backgroundColor: const Color(0xFFFF6B6B),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.error?.message ?? 'Failed to withdraw'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade700,
                      borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 28),
          const Text('Withdraw',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Withdraw from your wallet',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14),
          ),
          const SizedBox(height: 24),
          // Withdrawal Method Selection
          const Text('Withdraw To',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Row(
            children: [
              _WithdrawMethodChip(
                  icon: Icons.account_balance,
                  label: 'Bank Account',
                  isSelected: _selectedWithdrawMethod == 'bank',
                  onTap: () => setState(() => _selectedWithdrawMethod = 'bank')),
              const SizedBox(width: 12),
              _WithdrawMethodChip(
                  icon: Icons.qr_code,
                  label: 'UPI',
                  isSelected: _selectedWithdrawMethod == 'upi',
                  onTap: () => setState(() => _selectedWithdrawMethod = 'upi')),
            ],
          ),
          const SizedBox(height: 16),
          // Destination input
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1117),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _destinationController,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16),
              decoration: InputDecoration(
                hintText: _selectedWithdrawMethod == 'bank' 
                    ? 'Enter bank account number' 
                    : 'Enter UPI ID (e.g., mobile@upi)',
                hintStyle: const TextStyle(color: Colors.white24),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Amount input
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1117),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Text('₹',
                    style: TextStyle(
                        color: Colors.white54,
                        fontSize: 24,
                        fontWeight: FontWeight.w500)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      hintText: 'Enter amount',
                      hintStyle: TextStyle(color: Colors.white24),
                      border: InputBorder.none,
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_amountController.text.isNotEmpty)
            _buildValidationMessage(),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : () => _processWithdraw(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B6B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Withdraw',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _WithdrawMethodChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _WithdrawMethodChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFFF6B6B).withOpacity(0.2)
              : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFFFF6B6B) : Colors.white.withOpacity(0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? const Color(0xFFFF6B6B) : Colors.white70,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFFFF6B6B) : Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                )),
          ],
        ),
      ),
    );
  }
}

// ============================================
// LOADING WIDGET
// ============================================
class _LoadingWidget extends StatelessWidget {
  const _LoadingWidget();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      child: const Column(
        children: [
          CircularProgressIndicator(color: Color(0xFF00D9A5)),
          SizedBox(height: 16),
          Text('Loading transactions...',
              style: TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }
}

// ============================================
// STUB CLASSES
// ============================================
class IRCTCAddMoneyScreen extends StatelessWidget {
  const IRCTCAddMoneyScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Add Money')));
}

class IRCTCWithdrawScreen extends StatelessWidget {
  const IRCTCWithdrawScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Withdraw')));
}

class IRCTCTransactionHistoryScreen extends StatelessWidget {
  const IRCTCTransactionHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('History')));
}

class IRCTCAddTransactionSheet extends StatelessWidget {
  const IRCTCAddTransactionSheet({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(height: 200);
}

class IRCTCTransactionDetailSheet extends StatelessWidget {
  final IRCTCTransaction transaction;
  const IRCTCTransactionDetailSheet({super.key, required this.transaction});
  @override
  Widget build(BuildContext context) => const SizedBox(height: 300);
}
