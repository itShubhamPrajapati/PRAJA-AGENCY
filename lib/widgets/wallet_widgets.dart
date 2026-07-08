import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/wallet_operations_service.dart';
import '../utils/app_theme.dart';
import 'package:intl/intl.dart';

/// Enhanced wallet card with quick actions and mini statement
class EnhancedWalletCard extends StatelessWidget {
  final BookingId wallet;
  final VoidCallback? onAddMoney;
  final VoidCallback? onWithdraw;
  final VoidCallback? onTransfer;
  final VoidCallback? onExportPdf;
  final VoidCallback? onExportCsv;
  final List<WalletTransaction> lastTransactions;
  
  const EnhancedWalletCard({
    super.key,
    required this.wallet,
    this.onAddMoney,
    this.onWithdraw,
    this.onTransfer,
    this.onExportPdf,
    this.onExportCsv,
    this.lastTransactions = const [],
  });
  
  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryColor.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Main card content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wallet.bookingId,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Available Balance',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    // Wallet type badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getWalletTypeLabel(wallet.bookingId),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Balance
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: wallet.balance),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Text(
                      currencyFormat.format(value),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 20),
                
                // Quick action buttons
                Row(
                  children: [
                    _QuickActionButton(
                      icon: Icons.add_circle_outline,
                      label: 'Add',
                      onTap: onAddMoney,
                    ),
                    const SizedBox(width: 12),
                    _QuickActionButton(
                      icon: Icons.arrow_downward,
                      label: 'Withdraw',
                      onTap: onWithdraw,
                    ),
                    const SizedBox(width: 12),
                    _QuickActionButton(
                      icon: Icons.swap_horiz,
                      label: 'Transfer',
                      onTap: onTransfer,
                    ),
                    const SizedBox(width: 12),
                    _QuickActionButton(
                      icon: Icons.download,
                      label: 'Export',
                      onTap: () => _showExportOptions(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Mini statement section
          if (lastTransactions.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...lastTransactions.take(3).map((t) => _MiniTransactionItem(
                    transaction: t,
                    format: currencyFormat,
                  )),
                ],
              ),
            ),
        ],
      ),
    );
  }
  
  void _showExportOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Export Wallet Statement',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: const Text('Export to PDF',
                style: TextStyle(color: Colors.white)),
              subtitle: const Text('Download as PDF file',
                style: TextStyle(color: Colors.grey)),
              onTap: () {
                Navigator.pop(context);
                onExportPdf?.call();
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart, color: Colors.green),
              title: const Text('Export to CSV',
                style: TextStyle(color: Colors.white)),
              subtitle: const Text('Download as Excel/CSV file',
                style: TextStyle(color: Colors.grey)),
              onTap: () {
                Navigator.pop(context);
                onExportCsv?.call();
              },
            ),
          ],
        ),
      ),
    );
  }
  
  String _getWalletTypeLabel(String bookingId) {
    if (bookingId.toLowerCase().contains('main')) return 'Main';
    if (bookingId.toLowerCase().contains('travel')) return 'Travel';
    if (bookingId.toLowerCase().contains('savings')) return 'Savings';
    return 'Wallet';
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  
  const _QuickActionButton({
    required this.icon,
    required this.label,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniTransactionItem extends StatelessWidget {
  final WalletTransaction transaction;
  final NumberFormat format;
  
  const _MiniTransactionItem({
    required this.transaction,
    required this.format,
  });
  
  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type.isCredit;
    final dateFormat = DateFormat('dd MMM, HH:mm');
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            isCredit ? Icons.arrow_downward : Icons.arrow_upward,
            color: isCredit ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              transaction.description ?? transaction.type.displayName,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${isCredit ? '+' : '-'}${format.format(transaction.amount)}',
            style: TextStyle(
              color: isCredit ? Colors.green : Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Add Money Dialog
class AddMoneyDialog extends StatefulWidget {
  final String bookingId;
  final double currentBalance;
  
  const AddMoneyDialog({
    super.key,
    required this.bookingId,
    required this.currentBalance,
  });
  
  @override
  State<AddMoneyDialog> createState() => _AddMoneyDialogState();
}

class _AddMoneyDialogState extends State<AddMoneyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _upiController = TextEditingController();
  final _referenceController = TextEditingController();
  
  PaymentMethodAddMoney _selectedMethod = PaymentMethodAddMoney.upi;
  bool _isLoading = false;
  
  @override
  void dispose() {
    _amountController.dispose();
    _upiController.dispose();
    _referenceController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.darkSurface,
      title: const Text('Add Money',
        style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current balance
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Current Balance',
                      style: TextStyle(color: Colors.grey)),
                    Text(
                      '₹${widget.currentBalance.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Amount field
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  labelStyle: TextStyle(color: Colors.grey),
                  prefixText: '₹ ',
                  prefixStyle: TextStyle(color: Colors.white),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.primaryColor),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null) {
                    return 'Invalid amount';
                  }
                  final error = WalletOperationsService.instance.validateAddAmount(amount);
                  return error;
                },
              ),
              const SizedBox(height: 16),
              
              // Payment method
              const Text('Payment Method',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _MethodChip(
                    label: 'UPI',
                    icon: Icons.qr_code,
                    selected: _selectedMethod == PaymentMethodAddMoney.upi,
                    onTap: () => setState(() => _selectedMethod = PaymentMethodAddMoney.upi),
                  ),
                  _MethodChip(
                    label: 'Card',
                    icon: Icons.credit_card,
                    selected: _selectedMethod == PaymentMethodAddMoney.card,
                    onTap: () => setState(() => _selectedMethod = PaymentMethodAddMoney.card),
                  ),
                  _MethodChip(
                    label: 'Net Banking',
                    icon: Icons.account_balance,
                    selected: _selectedMethod == PaymentMethodAddMoney.netBanking,
                    onTap: () => setState(() => _selectedMethod = PaymentMethodAddMoney.netBanking),
                  ),
                ],
              ),
              
              // UPI ID field (if UPI selected)
              if (_selectedMethod == PaymentMethodAddMoney.upi) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _upiController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'UPI ID (optional)',
                    labelStyle: TextStyle(color: Colors.grey),
                    hintText: 'example@upi',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
              
              // Reference field
              const SizedBox(height: 16),
              TextFormField(
                controller: _referenceController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Reference/UTR (optional)',
                  labelStyle: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add Money'),
        ),
      ],
    );
  }
  
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    final result = await WalletOperationsService.instance.addMoney(
      bookingId: widget.bookingId,
      amount: double.parse(_amountController.text),
      method: _selectedMethod,
      upiId: _upiController.text.isNotEmpty ? _upiController.text : null,
      reference: _referenceController.text.isNotEmpty ? _referenceController.text : null,
    );
    
    setState(() => _isLoading = false);
    
    if (mounted) {
      Navigator.pop(context, result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success ? Colors.green : Colors.red,
        ),
      );
    }
  }
}

class _MethodChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  
  const _MethodChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        avatar: Icon(icon, size: 16,
          color: selected ? Colors.white : Colors.grey),
        label: Text(label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.grey,
            fontSize: 12,
          )),
        backgroundColor: selected
            ? AppTheme.primaryColor
            : Colors.white.withValues(alpha: 0.05),
        side: BorderSide(
          color: selected ? AppTheme.primaryColor : Colors.grey.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

/// Withdraw Dialog
class WithdrawDialog extends StatefulWidget {
  final String bookingId;
  final double currentBalance;
  
  const WithdrawDialog({
    super.key,
    required this.bookingId,
    required this.currentBalance,
  });
  
  @override
  State<WithdrawDialog> createState() => _WithdrawDialogState();
}

class _WithdrawDialogState extends State<WithdrawDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _upiController = TextEditingController();
  final _accountController = TextEditingController();
  final _ifscController = TextEditingController();
  
  WithdrawMethod _selectedMethod = WithdrawMethod.upi;
  bool _isLoading = false;
  
  @override
  void dispose() {
    _amountController.dispose();
    _upiController.dispose();
    _accountController.dispose();
    _ifscController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.darkSurface,
      title: const Text('Withdraw Money',
        style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current balance
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Available Balance',
                      style: TextStyle(color: Colors.grey)),
                    Text(
                      '₹${widget.currentBalance.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Amount field
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  labelStyle: TextStyle(color: Colors.grey),
                  prefixText: '₹ ',
                  prefixStyle: TextStyle(color: Colors.white),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null) {
                    return 'Invalid amount';
                  }
                  return WalletOperationsService.instance.validateWithdrawAmount(
                    amount, widget.currentBalance);
                },
              ),
              const SizedBox(height: 16),
              
              // Withdraw method
              const Text('Withdraw To',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _MethodChip(
                    label: 'UPI',
                    icon: Icons.qr_code,
                    selected: _selectedMethod == WithdrawMethod.upi,
                    onTap: () => setState(() => _selectedMethod = WithdrawMethod.upi),
                  ),
                  _MethodChip(
                    label: 'Bank',
                    icon: Icons.account_balance,
                    selected: _selectedMethod == WithdrawMethod.bankTransfer,
                    onTap: () => setState(() => _selectedMethod = WithdrawMethod.bankTransfer),
                  ),
                ],
              ),
              
              // UPI ID field
              if (_selectedMethod == WithdrawMethod.upi) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _upiController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'UPI ID',
                    labelStyle: TextStyle(color: Colors.grey),
                    hintText: 'example@upi',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter UPI ID';
                    }
                    return null;
                  },
                ),
              ],
              
              // Bank details
              if (_selectedMethod == WithdrawMethod.bankTransfer) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _accountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Account Number',
                    labelStyle: TextStyle(color: Colors.grey),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter account number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ifscController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'IFSC Code',
                    labelStyle: TextStyle(color: Colors.grey),
                    hintText: 'ABCD0123456',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter IFSC code';
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Withdraw'),
        ),
      ],
    );
  }
  
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    final result = await WalletOperationsService.instance.withdrawMoney(
      bookingId: widget.bookingId,
      amount: double.parse(_amountController.text),
      method: _selectedMethod,
      upiId: _upiController.text.isNotEmpty ? _upiController.text : null,
      bankAccountNumber: _accountController.text.isNotEmpty ? _accountController.text : null,
      bankIfsc: _ifscController.text.isNotEmpty ? _ifscController.text : null,
    );
    
    setState(() => _isLoading = false);
    
    if (mounted) {
      Navigator.pop(context, result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success ? Colors.green : Colors.red,
        ),
      );
    }
  }
}

/// Transaction Detail Dialog
class TransactionDetailDialog extends StatelessWidget {
  final WalletTransaction transaction;
  
  const TransactionDetailDialog({
    super.key,
    required this.transaction,
  });
  
  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm:ss');
    final currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    
    final isCredit = transaction.type.isCredit;
    
    return AlertDialog(
      backgroundColor: AppTheme.darkSurface,
      title: Row(
        children: [
          Icon(
            isCredit ? Icons.arrow_downward : Icons.arrow_upward,
            color: isCredit ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 8),
          Text(
            '${isCredit ? 'Credit' : 'Debit'} Transaction',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(label: 'Transaction ID', value: transaction.id),
            _DetailRow(
              label: 'Amount',
              value: '${isCredit ? '+' : '-'}${currencyFormat.format(transaction.amount)}',
              valueColor: isCredit ? Colors.green : Colors.red,
            ),
            _DetailRow(label: 'Date & Time', value: dateFormat.format(transaction.transactionDate)),
            _DetailRow(label: 'Type', value: transaction.type.displayName),
            _DetailRow(label: 'Description', value: transaction.description ?? '-'),
            _DetailRow(label: 'Reference', value: transaction.reference ?? '-'),
            _DetailRow(label: 'Balance Before', value: currencyFormat.format(transaction.balanceBefore)),
            _DetailRow(label: 'Balance After', value: currencyFormat.format(transaction.balanceAfter)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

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
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}