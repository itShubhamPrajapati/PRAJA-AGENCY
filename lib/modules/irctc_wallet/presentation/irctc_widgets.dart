/// Reusable widgets for IRCTC Wallet UI
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/irctc_model.dart';
import '../utils/irctc_formatters.dart';
import '../../../utils/app_theme.dart';
import 'irctc_controller.dart';
import 'irctc_screen.dart';

/// Account card widget showing wallet balance and summary
class IRCTCAccountCard extends StatelessWidget {
  final IRCTCAccount account;

  const IRCTCAccountCard({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    if (account.bookingId != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${account.bookingId}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  account.currency,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Available Balance',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            account.formattedBalance,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white30),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatItem(
                label: 'Spent',
                value: IRCTCFormatters.formatCurrency(account.totalSpent),
              ),
              _StatItem(
                label: 'Refunded',
                value: IRCTCFormatters.formatCurrency(account.totalRefund),
              ),
              _StatItem(
                label: 'Loss',
                value: IRCTCFormatters.formatCurrency(account.totalLoss),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small stat item in account card
class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Transaction tile widget for displaying transaction items
class IRCTCTransactionTile extends StatelessWidget {
  final IRCTCTransaction transaction;
  final VoidCallback? onTap;

  const IRCTCTransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == IRCTCTransactionType.credit ||
        transaction.type == IRCTCTransactionType.reverse;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _getTypeColor().withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  _getTypeIcon(),
                  color: _getTypeColor(),
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.reason,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    IRCTCFormatters.formatRelativeTime(transaction.date),
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Amount
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isCredit ? '+' : '-'}${transaction.formattedAmount}',
                  style: TextStyle(
                    color: _getTypeColor(),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (transaction.isReversed)
                  Text(
                    'Reversed',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor() {
    switch (transaction.type) {
      case IRCTCTransactionType.credit:
        return AppTheme.successColor;
      case IRCTCTransactionType.debit:
        return AppTheme.errorColor;
      case IRCTCTransactionType.loss:
        return AppTheme.warningColor;
      case IRCTCTransactionType.reverse:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon() {
    switch (transaction.type) {
      case IRCTCTransactionType.credit:
        return Icons.arrow_downward;
      case IRCTCTransactionType.debit:
        return Icons.arrow_upward;
      case IRCTCTransactionType.loss:
        return Icons.warning_amber;
      case IRCTCTransactionType.reverse:
        return Icons.undo;
    }
  }
}

/// Transaction detail bottom sheet
class IRCTCTransactionDetailSheet extends StatelessWidget {
  final IRCTCTransaction transaction;

  const IRCTCTransactionDetailSheet({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == IRCTCTransactionType.credit ||
        transaction.type == IRCTCTransactionType.reverse;

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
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
          const SizedBox(height: 24),
          // Amount
          Center(
            child: Text(
              '${isCredit ? '+' : '-'}${transaction.formattedAmount}',
              style: TextStyle(
                color: isCredit ? AppTheme.successColor : AppTheme.errorColor,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              transaction.typeDisplayName,
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Details
          _DetailRow(label: 'Reason', value: transaction.reason),
          _DetailRow(
            label: 'Date',
            value: IRCTCFormatters.formatDateTime(transaction.date),
          ),
          _DetailRow(
            label: 'Previous Balance',
            value: IRCTCFormatters.formatCurrency(transaction.previousBalance),
          ),
          _DetailRow(
            label: 'New Balance',
            value: IRCTCFormatters.formatCurrency(transaction.newBalance),
          ),
          if (transaction.ticketId != null)
            _DetailRow(label: 'Ticket ID', value: transaction.ticketId!),
          if (transaction.referenceNumber != null)
            _DetailRow(
              label: 'Reference',
              value: transaction.referenceNumber!,
            ),
          if (transaction.notes != null)
            _DetailRow(label: 'Notes', value: transaction.notes!),
          if (transaction.isReversed)
            _DetailRow(
              label: 'Status',
              value: 'Reversed',
              valueColor: AppTheme.warningColor,
            ),
          const SizedBox(height: 24),
          // Reverse button (only for non-reversed transactions)
          if (!transaction.isReversed &&
              transaction.type != IRCTCTransactionType.reverse)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showReverseDialog(context),
                icon: const Icon(Icons.undo),
                label: const Text('Reverse Transaction'),
              ),
            ),
        ],
      ),
    );
  }

  void _showReverseDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reverse Transaction'),
        content: const Text(
          'Are you sure you want to reverse this transaction? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement reverse logic
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Reverse'),
          ),
        ],
      ),
    );
  }
}

/// Detail row widget
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Create account dialog with booking ID registration
class IRCTCCreateAccountDialog extends StatefulWidget {
  const IRCTCCreateAccountDialog({super.key});

  @override
  State<IRCTCCreateAccountDialog> createState() => _IRCTCCreateAccountDialogState();
}

class _IRCTCCreateAccountDialogState extends State<IRCTCCreateAccountDialog> {
  final _nameController = TextEditingController();
  final _bookingIdController = TextEditingController();
  final _passwordController = TextEditingController();
  final _initialBalanceController = TextEditingController();
  final _thresholdController = TextEditingController(text: '1000');
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _bookingIdController.dispose();
    _passwordController.dispose();
    _initialBalanceController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.darkSurface,
      title: const Text('Add Booking ID', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Name field
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Name',
                labelStyle: TextStyle(color: Colors.white70),
                prefixIcon: Icon(Icons.person, color: Colors.white70),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Booking ID field
            TextField(
              controller: _bookingIdController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Booking ID',
                labelStyle: TextStyle(color: Colors.white70),
                prefixIcon: Icon(Icons.confirmation_number, color: Colors.white70),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Password field
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Password',
                labelStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.lock, color: Colors.white70),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.white70,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Initial Balance field
            TextField(
              controller: _initialBalanceController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Initial Balance',
                labelStyle: TextStyle(color: Colors.white70),
                prefixIcon: Icon(Icons.account_balance_wallet, color: Colors.white70),
                prefixText: '₹ ',
                prefixStyle: TextStyle(color: Colors.white),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Threshold field
            TextField(
              controller: _thresholdController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Low Balance Alert',
                labelStyle: TextStyle(color: Colors.white70),
                prefixIcon: Icon(Icons.warning_amber, color: Colors.white70),
                prefixText: '₹ ',
                prefixStyle: TextStyle(color: Colors.white),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          onPressed: _createAccount,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
          ),
          child: const Text('Add Account'),
        ),
      ],
    );
  }

  void _createAccount() async {
    final name = _nameController.text.trim();
    final bookingId = _bookingIdController.text.trim();
    final password = _passwordController.text.trim();
    
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter account name'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (bookingId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter booking ID'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final initialBalance = double.tryParse(_initialBalanceController.text) ?? 0.0;
    final threshold = double.tryParse(_thresholdController.text) ?? 1000.0;

    final controller = context.read<IRCTCWalletController>();
    final result = await controller.createAccount(
      name: name,
      bookingId: bookingId,
      password: password.isNotEmpty ? password : null,
      initialBalance: initialBalance,
      threshold: threshold,
    );

    if (mounted) {
      if (result.isSuccess) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking ID "$name" added successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Failed to create account'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}

/// Add transaction bottom sheet
class IRCTCAddTransactionSheet extends StatelessWidget {
  const IRCTCAddTransactionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Quick Actions',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          // Action buttons
          ListTile(
            leading: const Icon(Icons.add_circle, color: AppTheme.successColor),
            title: const Text('Add Money', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Add funds to wallet', style: TextStyle(color: Colors.grey)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const IRCTCAddMoneyScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.remove_circle, color: AppTheme.errorColor),
            title: const Text('Withdraw', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Withdraw funds from wallet', style: TextStyle(color: Colors.grey)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const IRCTCWithdrawScreen()),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// Note: IRCTCAddMoneyScreen and IRCTCWithdrawScreen are defined in irctc_screen.dart