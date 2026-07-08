import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/wallet_service.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import 'reports_screen.dart';

/// Complete Redesigned Wallet Screen
/// Each wallet operates independently with complete data isolation
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _isLoading = true;
  String? _selectedWalletId; // Track selected wallet for isolation
  String _searchQuery = '';
  String _filterType = 'all'; // Per-wallet filter
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final provider = context.read<AppProvider>();
      await provider.loadBookingIds();
      await provider.loadWalletTransactions();
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('HistoryScreen _loadData error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    await _loadData();
  }

  /// Get transactions ONLY for the selected wallet
  List<WalletTransaction> _getTransactionsForWallet(AppProvider provider, String walletId) {
    return provider.getWalletTransactionsForBookingId(walletId);
  }

  /// Get wallet by ID
  BookingId? _getWalletById(AppProvider provider, String walletId) {
    try {
      return provider.bookingIds.firstWhere((b) => b.id == walletId);
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: _buildAppBar(),
      body: _isLoading
          ? _buildLoadingState()
          : Consumer<AppProvider>(
              builder: (context, provider, child) {
                if (provider.bookingIds.isEmpty && !_isLoading) {
                  return _buildEmptyState();
                }
                // If a wallet is selected, show wallet detail view
                if (_selectedWalletId != null) {
                  final wallet = _getWalletById(provider, _selectedWalletId!);
                  if (wallet != null) {
                    return _buildWalletDetailView(provider, wallet);
                  }
                }
                // Otherwise show wallet list
                return _buildWalletListView(provider);
              },
            ),
      floatingActionButton: _selectedWalletId == null ? _buildFAB() : null,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.darkSurface,
      elevation: 0,
      leading: _selectedWalletId != null
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => setState(() => _selectedWalletId = null),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _selectedWalletId != null ? 'Wallet Details' : 'Wallet',
            style: AppTypography.headingMedium.copyWith(color: Colors.white),
          ),
          Text(
            DateFormat('EEEE, dd MMM yyyy').format(DateTime.now()),
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
          ),
        ],
      ),
      actions: _selectedWalletId == null
          ? [
              IconButton(
                icon: const Icon(Icons.search, color: Colors.white),
                onPressed: () => _showSearchDialog(),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list, color: Colors.white),
                onPressed: () => _showFilterDialog(),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (value) => _handleMenuAction(value),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'export_pdf', child: Text('Export PDF')),
                  const PopupMenuItem(value: 'export_csv', child: Text('Export CSV')),
                  const PopupMenuItem(value: 'refresh', child: Text('Refresh')),
                ],
              ),
            ]
          : [
              IconButton(
                icon: const Icon(Icons.search, color: Colors.white),
                onPressed: () => _showSearchDialog(),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list, color: Colors.white),
                onPressed: () => _showFilterDialog(),
              ),
            ],
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppTheme.primaryColor),
          const SizedBox(height: 16),
          Text(
            'Loading wallet...',
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 64,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Wallets Yet',
              style: AppTypography.headingSmall.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first wallet to start tracking\nyour finances and transactions',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[400], height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _showAddBookingIdDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Create Wallet'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ==================== WALLET LIST VIEW ====================
  Widget _buildWalletListView(AppProvider provider) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      color: AppTheme.primaryColor,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Total Balance Summary (all wallets combined)
          _buildTotalBalanceCard(provider),
          const SizedBox(height: 16),
          
          // Analytics & Reports Shortcut
          OutlinedButton.icon(
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('View Analytics & Reports'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.5)),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ReportsScreen()),
              );
            },
          ),
          const SizedBox(height: 24),
          
          // Individual Wallet Cards
          ...provider.bookingIds.map((wallet) => _buildWalletCard(provider, wallet)),
          
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildTotalBalanceCard(AppProvider provider) {
    final totalBalance = provider.bookingIds.fold(0.0, (sum, b) => sum + b.balance);
    final totalSpent = provider.bookingIds.fold(0.0, (sum, b) => sum + b.totalSpent);
    final totalRefunds = provider.bookingIds.fold(0.0, (sum, b) => sum + b.totalRefund);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Balance',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${totalBalance.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${provider.bookingIds.length} Wallets',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTotalStatItem('Total Spent', '₹${totalSpent.toStringAsFixed(0)}', AppTheme.errorColor, Icons.arrow_downward),
              _buildTotalStatItem('Refunds', '₹${totalRefunds.toStringAsFixed(0)}', AppTheme.successColor, Icons.arrow_upward),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalStatItem(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  /// ==================== INDIVIDUAL WALLET CARD ====================
  Widget _buildWalletCard(AppProvider provider, BookingId wallet) {
    // Get transactions for this wallet
    final allTransactions = provider.getWalletTransactionsForBookingId(wallet.id);
    final transactionCount = allTransactions.length;
    final recentTransactions = allTransactions.take(4).toList();
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: wallet.isLowBalance 
              ? AppTheme.warningColor.withValues(alpha: 0.5) 
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wallet Header Area
          GestureDetector(
            onTap: () => setState(() => _selectedWalletId = wallet.id),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet,
                          color: AppTheme.primaryColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    wallet.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  margin: const EdgeInsets.only(left: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[800],
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    wallet.walletType.toUpperCase(),
                                    style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              wallet.bookingId,
                              style: TextStyle(color: Colors.grey[400], fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Available Balance', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                          const SizedBox(height: 2),
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: wallet.balance),
                            duration: const Duration(milliseconds: 800),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, child) {
                              return Text(
                                NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2).format(value),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: wallet.isLowBalance 
                              ? AppTheme.warningColor.withValues(alpha: 0.2) 
                              : AppTheme.successColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          wallet.walletStatus,
                          style: TextStyle(
                            color: wallet.isLowBalance ? AppTheme.warningColor : AppTheme.successColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          // Quick Actions Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQuickAction(Icons.add, 'Add Money', AppTheme.successColor, () => _showAddMoneySheet(provider, wallet)),
                _buildQuickAction(Icons.account_balance, 'Withdraw', Colors.blue, () => _showWithdrawSheet(provider, wallet)),
                _buildQuickAction(Icons.swap_horiz, 'Transfer', Colors.orange, () => _showTransferSheet(provider, wallet)),
              ],
            ),
          ),
          
          // Mini Statement List
          if (recentTransactions.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Recent Transactions',
                style: TextStyle(color: Colors.grey[400], fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            ...recentTransactions.map((tx) {
              final isCredit = tx.type.isCredit;
              final color = isCredit ? AppTheme.successColor : AppTheme.errorColor;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                      color: color,
                      size: 14,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tx.displayDescription,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${isCredit ? '+' : '-'}₹${tx.amount.toStringAsFixed(2)}',
                      style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
          
          // View Full Statement Button
          GestureDetector(
            onTap: () => setState(() => _selectedWalletId = wallet.id),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'View Full Statement ($transactionCount)',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward, color: AppTheme.primaryColor, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // Modals Implementation
  void _showAddMoneySheet(AppProvider provider, BookingId wallet) {
    final amountController = TextEditingController();
    String selectedMethod = 'UPI';
    final methods = ['UPI', 'Credit Card', 'Net Banking'];
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Add Money', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                        prefixIcon: Icon(Icons.currency_rupee, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Payment Method', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: methods.map((m) => ChoiceChip(
                        label: Text(m),
                        selected: selectedMethod == m,
                        onSelected: (val) {
                          if (val) setModalState(() => selectedMethod = m);
                        },
                      )).toList(),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isProcessing ? null : () async {
                        final amount = double.tryParse(amountController.text) ?? 0;
                        if (amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount'), backgroundColor: AppTheme.errorColor));
                          return;
                        }
                        
                        setModalState(() => isProcessing = true);
                        
                        // Simulate network delay
                        await Future.delayed(const Duration(seconds: 1));
                        
                        final result = await walletService.addMoney(
                          bookingId: wallet.id,
                          amount: amount,
                          description: 'Added via $selectedMethod',
                          appProvider: provider,
                        );
                        
                        if (!mounted) return;
                        
                        if (result.isSuccess) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Money added successfully'), backgroundColor: AppTheme.successColor));
                        } else {
                          setModalState(() => isProcessing = false);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error?.message ?? 'Failed'), backgroundColor: AppTheme.errorColor));
                        }
                      },
                      child: isProcessing 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Proceed to Pay', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  void _showWithdrawSheet(AppProvider provider, BookingId wallet) {
    final amountController = TextEditingController();
    final accountController = TextEditingController();
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Withdraw to Bank', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Available: ₹${wallet.balance.toStringAsFixed(2)}', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                        prefixIcon: Icon(Icons.currency_rupee, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: accountController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Bank Account or UPI ID',
                        prefixIcon: Icon(Icons.account_balance, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isProcessing ? null : () async {
                        final amount = double.tryParse(amountController.text) ?? 0;
                        if (amount <= 0 || amount > wallet.balance) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid amount'), backgroundColor: AppTheme.errorColor));
                          return;
                        }
                        if (accountController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter Account details'), backgroundColor: AppTheme.errorColor));
                          return;
                        }
                        
                        setModalState(() => isProcessing = true);
                        await Future.delayed(const Duration(seconds: 1)); // Simulate processing
                        
                        final result = await walletService.withdrawMoney(
                          bookingId: wallet.id,
                          amount: amount,
                          description: 'Withdrawal to ${accountController.text.trim()}',
                          appProvider: provider,
                        );
                        
                        if (!mounted) return;
                        
                        if (result.isSuccess) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal initiated'), backgroundColor: AppTheme.successColor));
                        } else {
                          setModalState(() => isProcessing = false);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error?.message ?? 'Failed'), backgroundColor: AppTheme.errorColor));
                        }
                      },
                      child: isProcessing 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Withdraw', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  void _showTransferSheet(AppProvider provider, BookingId wallet) {
    final amountController = TextEditingController();
    BookingId? selectedDestination;
    bool isProcessing = false;
    
    // Filter out the current wallet from destinations
    final destinations = provider.bookingIds.where((b) => b.id != wallet.id).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Transfer to Wallet', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Available: ₹${wallet.balance.toStringAsFixed(2)}', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                        prefixIcon: Icon(Icons.currency_rupee, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (destinations.isEmpty)
                      const Text('No other wallets to transfer to.', style: TextStyle(color: Colors.red))
                    else
                      DropdownButtonFormField<BookingId>(
                        dropdownColor: AppTheme.darkCard,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Destination Wallet',
                          prefixIcon: Icon(Icons.account_balance_wallet, color: Colors.white70),
                        ),
                        items: destinations.map((d) => DropdownMenuItem(
                          value: d,
                          child: Text('${d.name} (${d.walletType})'),
                        )).toList(),
                        onChanged: (val) {
                          setModalState(() => selectedDestination = val);
                        },
                      ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isProcessing || destinations.isEmpty ? null : () async {
                        final amount = double.tryParse(amountController.text) ?? 0;
                        if (amount <= 0 || amount > wallet.balance) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid amount'), backgroundColor: AppTheme.errorColor));
                          return;
                        }
                        if (selectedDestination == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select destination'), backgroundColor: AppTheme.errorColor));
                          return;
                        }
                        
                        setModalState(() => isProcessing = true);
                        await Future.delayed(const Duration(seconds: 1)); // Simulate processing
                        
                        final result = await walletService.transferMoney(
                          fromBookingId: wallet.id,
                          toBookingId: selectedDestination!.id,
                          amount: amount,
                          appProvider: provider,
                        );
                        
                        if (!mounted) return;
                        
                        if (result.isSuccess) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transfer successful'), backgroundColor: AppTheme.successColor));
                        } else {
                          setModalState(() => isProcessing = false);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error?.message ?? 'Failed'), backgroundColor: AppTheme.errorColor));
                        }
                      },
                      child: isProcessing 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Transfer Now', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  /// ==================== WALLET DETAIL VIEW (ISOLATED) ====================
  Widget _buildWalletDetailView(AppProvider provider, BookingId wallet) {
    // Get ONLY this wallet's transactions
    final allTransactions = _getTransactionsForWallet(provider, wallet.id);
    final dynamicTicketCount = allTransactions.where((t) => t.type == WalletTransactionType.debit).length;
    
    // Apply filters to THIS wallet's transactions only
    var filteredTransactions = allTransactions;
    
    // Filter by type
    if (_filterType != 'all') {
      filteredTransactions = filteredTransactions.where((t) {
        switch (_filterType) {
          case 'credit':
            return t.type == WalletTransactionType.credit;
          case 'debit':
            return t.type == WalletTransactionType.debit;
          case 'refund':
            return t.type == WalletTransactionType.refund;
          default:
            return true;
        }
      }).toList();
    }
    
    // Filter by date range
    if (_filterStartDate != null) {
      filteredTransactions = filteredTransactions.where((t) {
        return t.transactionDate.isAfter(_filterStartDate!.subtract(const Duration(days: 1)));
      }).toList();
    }
    if (_filterEndDate != null) {
      filteredTransactions = filteredTransactions.where((t) {
        return t.transactionDate.isBefore(_filterEndDate!.add(const Duration(days: 1)));
      }).toList();
    }
    
    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filteredTransactions = filteredTransactions.where((t) {
        return t.displayDescription.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               (t.relatedTicketId?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
      }).toList();
    }
    
    // Sort by date (newest first)
    filteredTransactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

    return RefreshIndicator(
      onRefresh: _refreshData,
      color: AppTheme.primaryColor,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Wallet Balance Header (ISOLATED to this wallet)
          _buildWalletBalanceHeader(wallet),
          const SizedBox(height: 16),
          
          // Filter Chips (per wallet)
          _buildFilterChips(),
          const SizedBox(height: 16),
          
          // Transaction Statement Header
          _buildTransactionStatementHeader(wallet),
          
          // Transaction List (ISOLATED to this wallet)
          if (filteredTransactions.isEmpty)
            _buildEmptyTransactionState(allTransactions.isEmpty)
          else
            _buildTransactionList(filteredTransactions, wallet),
          
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildWalletBalanceHeader(BookingId wallet) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Wallet Name Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              wallet.name,
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          
          // Current Balance
          Text(
            '₹${wallet.balance.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Current Balance',
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
          ),
          
          const SizedBox(height: 16),
          
          // Stats for THIS wallet only - using dynamic ticket count
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildWalletHeaderStat('Spent', '₹${wallet.totalSpent.toStringAsFixed(0)}', Colors.red),
              Container(width: 1, height: 30, color: Colors.grey.shade700),
              _buildWalletHeaderStat('Refunds', '₹${wallet.totalRefund.toStringAsFixed(0)}', Colors.green),
              Container(width: 1, height: 30, color: Colors.grey.shade700),
              _buildWalletHeaderStat('Tickets', wallet.ticketCount.toString(), AppTheme.primaryColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWalletHeaderStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: Colors.grey[500], fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildTransactionStatementHeader(BookingId wallet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long, color: Colors.white70, size: 18),
          const SizedBox(width: 8),
          Text(
            'Transaction Statement - ${wallet.name}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip('All', 'all', null),
          const SizedBox(width: 8),
          _buildFilterChip('Credit', 'credit', Colors.green),
          const SizedBox(width: 8),
          _buildFilterChip('Debit', 'debit', Colors.red),
          const SizedBox(width: 8),
          _buildFilterChip('Refund', 'refund', Colors.blue),
          if (_filterStartDate != null || _filterEndDate != null) ...[
            const SizedBox(width: 8),
            _buildFilterChip('Date Filter', 'date', Colors.orange),
          ],
          if (_searchQuery.isNotEmpty || _filterType != 'all' || _filterStartDate != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  _searchQuery = '';
                  _filterType = 'all';
                  _filterStartDate = null;
                  _filterEndDate = null;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.red, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.close, color: Colors.red, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'Clear',
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, Color? color) {
    final isSelected = _filterType == value;
    final chipColor = color ?? AppTheme.primaryColor;
    
    return GestureDetector(
      onTap: () {
        if (value == 'date') {
          _showFilterDialog();
        } else {
          setState(() => _filterType = value);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? chipColor.withValues(alpha: 0.2) : AppTheme.darkCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? chipColor : Colors.grey.shade700,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (color != null) ...[
              Icon(
                isSelected ? Icons.check_circle : Icons.circle_outlined,
                color: chipColor,
                size: 14,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? chipColor : Colors.grey[400],
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyTransactionState(bool noTransactions) {
    return Container(
      margin: const EdgeInsets.only(top: 1),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long, size: 48, color: Colors.grey.shade600),
          const SizedBox(height: 12),
          Text(
            noTransactions ? 'No transactions yet' : 'No matching transactions',
            style: TextStyle(color: Colors.grey[500]),
          ),
          if (noTransactions)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Transactions for this wallet will appear here',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionList(List<WalletTransaction> transactions, BookingId wallet) {
    // Group transactions by date (for this wallet only)
    final groupedTransactions = _groupTransactionsByDate(transactions);
    
    return Container(
      margin: const EdgeInsets.only(top: 1),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: groupedTransactions.length,
        itemBuilder: (context, index) {
          final date = groupedTransactions.keys.elementAt(index);
          final dateTransactions = groupedTransactions[date]!;
          
          return Column(
            children: [
              // Date Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.grey.shade900,
                child: Row(
                  children: [
                    Text(
                      _formatDateHeader(date),
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${dateTransactions.length} transaction${dateTransactions.length > 1 ? 's' : ''}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 11),
                    ),
                  ],
                ),
              ),
              // Transactions for this date
              ...dateTransactions.asMap().entries.map((entry) {
                final transaction = entry.value;
                final isLast = entry.key == dateTransactions.length - 1 && index == groupedTransactions.length - 1;
                return _TransactionListItem(
                  transaction: transaction,
                  isLast: isLast,
                  onTap: () => _showTransactionDetail(context, transaction),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Map<DateTime, List<WalletTransaction>> _groupTransactionsByDate(List<WalletTransaction> transactions) {
    final Map<DateTime, List<WalletTransaction>> grouped = {};
    for (var transaction in transactions) {
      final date = DateTime(
        transaction.transactionDate.year,
        transaction.transactionDate.month,
        transaction.transactionDate.day,
      );
      if (!grouped.containsKey(date)) {
        grouped[date] = [];
      }
      grouped[date]!.add(transaction);
    }
    return grouped;
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    
    if (date == today) {
      return 'Today';
    } else if (date == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('dd MMM yyyy').format(date);
    }
  }

  /// Show transaction detail bottom sheet
  void _showTransactionDetail(BuildContext context, WalletTransaction transaction) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _TransactionDetailSheet(
        transaction: transaction,
      ),
    );
  }

  Widget _buildFAB() {
    // Use FAB with + icon only (no text)
    return FloatingActionButton(
      heroTag: 'history_fab',
      onPressed: () => _showAddBookingIdDialog(),
      backgroundColor: AppTheme.primaryColor,
      child: const Icon(Icons.add, color: Colors.white),
    );
  }

  void _showAddBookingIdDialog() {
    final nameController = TextEditingController();
    final bookingIdController = TextEditingController();
    final passwordController = TextEditingController();
    final balanceController = TextEditingController(text: '0');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: const Text('Create New Wallet', style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Wallet Name',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: const Icon(Icons.person, color: AppTheme.primaryColor),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: bookingIdController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Booking ID',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: const Icon(Icons.confirmation_number, color: AppTheme.primaryColor),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                style: const TextStyle(color: Colors.white),
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password (Optional)',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: const Icon(Icons.lock, color: Colors.grey),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: balanceController,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Initial Balance',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: const Icon(Icons.currency_rupee, color: AppTheme.successColor),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty || bookingIdController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name and Booking ID are required')),
                );
                return;
              }
              
              final initialBalance = double.tryParse(balanceController.text) ?? 0.0;
              
              final newBookingId = BookingId(
                name: nameController.text,
                bookingId: bookingIdController.text,
                password: passwordController.text,
                balance: initialBalance,
              );
              
              try {
                await context.read<AppProvider>().addBookingId(newBookingId);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Wallet "${newBookingId.name}" created with ₹${initialBalance.toStringAsFixed(2)}'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.errorColor),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showSearchDialog() {
    final searchController = TextEditingController(text: _searchQuery);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: const Text('Search Transactions', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: searchController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter search term...',
            hintStyle: TextStyle(color: Colors.grey[500]),
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onSubmitted: (value) {
            Navigator.pop(context);
            setState(() => _searchQuery = value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _searchQuery = '');
            },
            child: const Text('Clear'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _searchQuery = searchController.text);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    DateTime? startDate = _filterStartDate;
    DateTime? endDate = _filterEndDate;
    String selectedType = _filterType;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.darkSurface,
          title: const Text('Filter Transactions', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Type Filter
              DropdownButtonFormField<String>(
                value: selectedType,
                dropdownColor: AppTheme.darkCard,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Transaction Type',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Types')),
                  DropdownMenuItem(value: 'credit', child: Text('Credit')),
                  DropdownMenuItem(value: 'debit', child: Text('Debit')),
                  DropdownMenuItem(value: 'refund', child: Text('Refund')),
                ],
                onChanged: (value) {
                  setDialogState(() => selectedType = value ?? 'all');
                },
              ),
              const SizedBox(height: 16),
              
              // Date Range
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: startDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setDialogState(() => startDate = date);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade700),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('From', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              startDate != null ? DateFormat('dd MMM yyyy').format(startDate!) : 'Select',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: endDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setDialogState(() => endDate = date);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade700),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('To', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              endDate != null ? DateFormat('dd MMM yyyy').format(endDate!) : 'Select',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _filterType = 'all';
                  _filterStartDate = null;
                  _filterEndDate = null;
                });
              },
              child: const Text('Clear All'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _filterType = selectedType;
                  _filterStartDate = startDate;
                  _filterEndDate = endDate;
                });
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  void _handleMenuAction(String action) async {
    switch (action) {
      case 'export_pdf':
        await _exportToPDF();
        break;
      case 'export_csv':
        await _exportToCSV();
        break;
      case 'refresh':
        await _refreshData();
        break;
    }
  }

  Future<void> _exportToPDF() async {
    setState(() => _isExporting = true);
    
    try {
      final provider = context.read<AppProvider>();
      List<WalletTransaction> transactions;
      
      // If wallet is selected, export ONLY that wallet's transactions
      if (_selectedWalletId != null) {
        transactions = _getTransactionsForWallet(provider, _selectedWalletId!);
      } else {
        // Export all wallets combined
        transactions = [];
        for (var bookingId in provider.bookingIds) {
          transactions.addAll(provider.getWalletTransactionsForBookingId(bookingId.id));
        }
      }
      
      if (_filterStartDate != null) {
        transactions = transactions.where((t) => t.transactionDate.isAfter(_filterStartDate!.subtract(const Duration(days: 1)))).toList();
      }
      if (_filterEndDate != null) {
        transactions = transactions.where((t) => t.transactionDate.isBefore(_filterEndDate!.add(const Duration(days: 1)))).toList();
      }
      if (_filterType != 'all') {
        transactions = transactions.where((t) {
          switch (_filterType) {
            case 'credit': return t.type == WalletTransactionType.credit;
            case 'debit': return t.type == WalletTransactionType.debit;
            case 'refund': return t.type == WalletTransactionType.refund;
            default: return true;
          }
        }).toList();
      }
      
      transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
      
      final pdf = pw.Document();
      
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => [
            // Header
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    _selectedWalletId != null 
                        ? 'Wallet Statement - ${provider.bookingIds.firstWhere((b) => b.id == _selectedWalletId).name}'
                        : 'All Wallets Statement',
                    style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(DateFormat('dd MMM yyyy').format(DateTime.now()), style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            
            // Summary
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _pdfStatItem('Total Balance', _selectedWalletId != null
                      ? '₹${provider.bookingIds.firstWhere((b) => b.id == _selectedWalletId).balance.toStringAsFixed(2)}'
                      : '₹${provider.bookingIds.fold(0.0, (sum, b) => sum + b.balance).toStringAsFixed(2)}'),
                  _pdfStatItem('Total Transactions', transactions.length.toString()),
                  _pdfStatItem('Date Range', _filterStartDate != null 
                      ? '${DateFormat('dd/MM/yy').format(_filterStartDate!)} - ${DateFormat('dd/MM/yy').format(_filterEndDate ?? DateTime.now())}' 
                      : 'All'),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            
            // Table Header
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              color: PdfColors.grey200,
              child: pw.Row(
                children: [
                  pw.Expanded(flex: 2, child: pw.Text('Date & Time', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 3, child: pw.Text('Description', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(child: pw.Text('Type', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(child: pw.Text('Amount', style: pw.TextStyle(fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                  pw.Expanded(child: pw.Text('Balance', style: pw.TextStyle(fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                ],
              ),
            ),
            
            // Table Rows
            ...transactions.map((t) => pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200)),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(flex: 2, child: pw.Text(DateFormat('dd MMM yyyy, hh:mm a').format(t.transactionDate), style: const pw.TextStyle(fontSize: 10))),
                  pw.Expanded(flex: 3, child: pw.Text(t.displayDescription, style: const pw.TextStyle(fontSize: 10))),
                  pw.Expanded(child: pw.Text(t.type.displayName, style: const pw.TextStyle(fontSize: 10))),
                  pw.Expanded(
                    child: pw.Text(
                      '${t.type == WalletTransactionType.credit || t.type == WalletTransactionType.refund ? '+' : '-'}₹${t.amount.toStringAsFixed(2)}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: t.type == WalletTransactionType.credit || t.type == WalletTransactionType.refund ? PdfColors.green : PdfColors.red,
                      ),
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                  pw.Expanded(child: pw.Text('₹${t.balanceAfter.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right)),
                ],
              ),
            )),
          ],
        ),
      );
      
      final output = await getTemporaryDirectory();
      final file = File('${output.path}/wallet_statement_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF exported to ${file.path}'), backgroundColor: AppTheme.successColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }

  pw.Widget _pdfStatItem(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  Future<void> _exportToCSV() async {
    setState(() => _isExporting = true);
    
    try {
      final provider = context.read<AppProvider>();
      List<WalletTransaction> transactions;
      
      // If wallet is selected, export ONLY that wallet's transactions
      if (_selectedWalletId != null) {
        transactions = _getTransactionsForWallet(provider, _selectedWalletId!);
      } else {
        // Export all wallets combined
        transactions = [];
        for (var bookingId in provider.bookingIds) {
          transactions.addAll(provider.getWalletTransactionsForBookingId(bookingId.id));
        }
      }
      
      if (_filterStartDate != null) {
        transactions = transactions.where((t) => t.transactionDate.isAfter(_filterStartDate!.subtract(const Duration(days: 1)))).toList();
      }
      if (_filterEndDate != null) {
        transactions = transactions.where((t) => t.transactionDate.isBefore(_filterEndDate!.add(const Duration(days: 1)))).toList();
      }
      if (_filterType != 'all') {
        transactions = transactions.where((t) {
          switch (_filterType) {
            case 'credit': return t.type == WalletTransactionType.credit;
            case 'debit': return t.type == WalletTransactionType.debit;
            case 'refund': return t.type == WalletTransactionType.refund;
            default: return true;
          }
        }).toList();
      }
      
      transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
      
      final csvBuffer = StringBuffer();
      csvBuffer.writeln('Date,Time,Description,Type,Amount,Balance,Ticket ID');
      
      for (var t in transactions) {
        csvBuffer.writeln(
          '${DateFormat('dd/MM/yyyy').format(t.transactionDate)},'
          '${DateFormat('hh:mm a').format(t.transactionDate)},'
          '"${t.displayDescription}",'
          '${t.type.displayName},'
          '${t.type == WalletTransactionType.credit || t.type == WalletTransactionType.refund ? '+' : '-'}${t.amount.toStringAsFixed(2)},'
          '${t.balanceAfter.toStringAsFixed(2)},'
          '${t.relatedTicketId ?? ""}'
        );
      }
      
      final output = await getTemporaryDirectory();
      final file = File('${output.path}/wallet_statement_${DateTime.now().millisecondsSinceEpoch}.csv');
      await file.writeAsString(csvBuffer.toString());
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV exported to ${file.path}'), backgroundColor: AppTheme.successColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }
}

/// Transaction List Item Widget with Proper Alignment
class _TransactionListItem extends StatelessWidget {
  final WalletTransaction transaction;
  final bool isLast;
  final VoidCallback? onTap; // Add callback

  const _TransactionListItem({
    required this.transaction,
    this.isLast = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == WalletTransactionType.credit || 
                     transaction.type == WalletTransactionType.refund;
    final color = isCredit ? AppTheme.successColor : AppTheme.errorColor;
    final sign = isCredit ? '+' : '-';
    final dateFormat = DateFormat('dd MMM, hh:mm a');

    return InkWell(
      onTap: onTap, // Use callback
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: isLast 
              ? null 
              : Border(bottom: BorderSide(color: Colors.grey.shade800, width: 0.5)),
        ),
        child: Row(
          children: [
            // Type Icon
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                color: color,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            
            // Description and Date
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.displayDescription,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        dateFormat.format(transaction.transactionDate),
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 11,
                        ),
                      ),
                      if (transaction.relatedTicketId != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Ticket',
                            style: TextStyle(
                              color: AppTheme.primaryColor.withValues(alpha: 0.8),
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
            ),
          ),
          
          // Amount
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sign₹${transaction.amount.toStringAsFixed(0)}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  transaction.type == WalletTransactionType.debit ? 'Debit' : 'Credit',
                  style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 9),
                ),
              ],
            ),
          ),
          
          // Balance
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${transaction.balanceAfter.toStringAsFixed(0)}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Balance',
                    style: TextStyle(color: Colors.grey[500], fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }
}

/// Transaction Detail Sheet - Shows detailed info for each transaction
class _TransactionDetailSheet extends StatelessWidget {
  final WalletTransaction transaction;

  const _TransactionDetailSheet({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == WalletTransactionType.credit ||
                     transaction.type == WalletTransactionType.refund;
    final color = isCredit ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    final sign = isCredit ? '+' : '-';

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade600,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title
          const Text(
            'Transaction Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // Amount
          Center(
            child: Column(
              children: [
                Text(
                  '$sign${NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(transaction.amount)}',
                  style: TextStyle(
                    color: color,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    transaction.type.displayName.toUpperCase(),
                    style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Details
          _DetailItem(label: 'Transaction ID', value: '#${transaction.id.substring(0, 8).toUpperCase()}'),
          _DetailItem(label: 'Description', value: transaction.displayDescription),
          _DetailItem(label: 'Date & Time', value: _formatDateTime(transaction.transactionDate)),
          _DetailItem(label: 'Amount', value: '$sign${NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(transaction.amount)}'),
          _DetailItem(label: 'Balance Before', value: NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(transaction.balanceBefore)),
          _DetailItem(label: 'Balance After', value: NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(transaction.balanceAfter)),
          if (transaction.reference != null)
            _DetailItem(label: 'Reference', value: transaction.reference!),
          if (transaction.relatedTicketId != null)
            _DetailItem(label: 'Ticket ID', value: transaction.relatedTicketId!),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

/// Simple detail row widget
class _DetailItem extends StatelessWidget {
  final String label;
  final String value;

  const _DetailItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 14)),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
