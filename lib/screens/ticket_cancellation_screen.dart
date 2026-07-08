import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/services.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// Dedicated ticket cancellation screen with refund interface
/// Allows users to input exact refund amount and calculates profit/loss
/// 
/// Financial Calculation:
/// - profit = customerPaid - ticketPrice - refundToCustomer + refundFromIRCTC
class TicketCancellationScreen extends StatefulWidget {
  final Ticket ticket;
  
  const TicketCancellationScreen({
    super.key,
    required this.ticket,
  });

  @override
  State<TicketCancellationScreen> createState() => _TicketCancellationScreenState();
}

class _TicketCancellationScreenState extends State<TicketCancellationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _refundToCustomerController = TextEditingController();
  final _refundFromIRCTCController = TextEditingController();
  final _notesController = TextEditingController();
  
  bool _isProcessing = false;
  RefundCalculation? _previewCalculation;
  double _previewProfit = 0;
  bool _isProfit = true;
  
  @override
  void initState() {
    super.initState();
    // Initialize with customer's paid amount as default refund
    _refundToCustomerController.text = widget.ticket.paid.toStringAsFixed(2);
    // IRCTC refund defaults to same amount (assuming full refund from railway)
    _refundFromIRCTCController.text = widget.ticket.paid.toStringAsFixed(2);
    _updatePreview();
  }
  
  @override
  void dispose() {
    _refundToCustomerController.dispose();
    _refundFromIRCTCController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Default cancellation fee percentage (10%)
  static const double defaultCancellationFeePercent = 0.10;

  /// Calculate cancellation fee (10% of ticket price by default)
  double get _cancellationFee {
    return widget.ticket.price * defaultCancellationFeePercent;
  }
  
  void _updatePreview() {
    final refundToCustomer = double.tryParse(_refundToCustomerController.text) ?? 0;
    final refundFromIRCTC = double.tryParse(_refundFromIRCTCController.text) ?? 0;
    
    setState(() {
      _previewCalculation = refundService.calculateRefund(
        ticketTotalAmount: widget.ticket.costPrice,
        amountPaid: widget.ticket.paid,
        refundAmountGiven: refundToCustomer,
        refundFromIRCTC: refundFromIRCTC,
      );
      
      // Calculate cancellation profit using strict costPrice
      double netRevenue = widget.ticket.amountPaid - refundToCustomer;
      double netCost = widget.ticket.costPrice - refundFromIRCTC;
      _previewProfit = netRevenue - netCost;
      _isProfit = _previewProfit >= 0;
    });
  }

  /// Apply quick amount with cancellation fee automatically
  void _applyQuickAmountWithFee(double percentage) {
    final amount = widget.ticket.paid * percentage;
    _refundToCustomerController.text = amount.toStringAsFixed(2);
    _refundFromIRCTCController.text = (amount - _cancellationFee).toStringAsFixed(2);
    _updatePreview();
  }
  
  Future<void> _processCancellation() async {
    if (!_formKey.currentState!.validate()) return;
    
    final refundToCustomer = double.parse(_refundToCustomerController.text);
    final refundFromIRCTC = double.tryParse(_refundFromIRCTCController.text) ?? 0;
    
    setState(() => _isProcessing = true);
    
    try {
      final appProvider = context.read<AppProvider>();
      
      final result = await refundService.processCancellation(
        ticket: widget.ticket,
        refundToCustomer: refundToCustomer,
        refundFromIRCTC: refundFromIRCTC,
        notes: _notesController.text.isNotEmpty 
            ? _notesController.text 
            : 'Cancelled via app',
        appProvider: appProvider,
      );
      
      if (!mounted) return;
      
      if (result.isSuccess) {
        // Show success dialog with profit/loss
        final data = result.data;
        if (data != null) {
          _showResultDialog(data, refundToCustomer, refundFromIRCTC);
        } else {
          _showErrorSnackBar('Unexpected error: No data returned');
        }
      } else {
        // Show error
        _showErrorSnackBar(result.error.userMessage);
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('An unexpected error occurred: $e');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
  
  void _showResultDialog(Ticket cancelledTicket, double refundToCustomer, double refundFromIRCTC) {
    final cancellationProfit = cancelledTicket.cancellationProfit;
    final isProfit = cancelledTicket.isCancellationProfit;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.check_circle,
              color: AppDesignSystem.success,
              size: 28,
            ),
            const SizedBox(width: 12),
            const Text('Ticket Cancelled'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildResultRow(
              'PNR',
              cancelledTicket.pnrNumber,
            ),
            _buildResultRow(
              'Ticket Price',
              '₹${widget.ticket.price.toStringAsFixed(2)}',
            ),
            _buildResultRow(
              'Customer Paid',
              '₹${widget.ticket.paid.toStringAsFixed(2)}',
            ),
            _buildResultRow(
              'Refund to Customer',
              '₹${refundToCustomer.toStringAsFixed(2)}',
            ),
            _buildResultRow(
              'Refund from IRCTC',
              '₹${refundFromIRCTC.toStringAsFixed(2)}',
            ),
            const Divider(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isProfit 
                    ? AppDesignSystem.profitLight 
                    : AppDesignSystem.lossLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isProfit 
                            ? Icons.trending_up 
                            : Icons.trending_down,
                        color: isProfit 
                            ? AppDesignSystem.profit 
                            : AppDesignSystem.loss,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${isProfit ? "Profit" : "Loss"}: ₹${cancellationProfit.abs().toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isProfit 
                              ? AppDesignSystem.profit 
                              : AppDesignSystem.loss,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Formula: netRevenue - netCost',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppDesignSystem.darkTextTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back to previous screen
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildResultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppDesignSystem.darkTextSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
  
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppDesignSystem.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
    
    return Scaffold(
      backgroundColor: AppDesignSystem.darkBackground,
      appBar: AppBar(
        title: const Text('Cancel Ticket'),
        backgroundColor: AppDesignSystem.darkBackground,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ticket Info Card
              _buildTicketInfoCard(dateFormat),
              const SizedBox(height: 24),
              
              // Financial Summary Card
              _buildFinancialSummaryCard(currencyFormat),
              const SizedBox(height: 24),
              
              // Refund to Customer Input
              _buildRefundToCustomerSection(),
              const SizedBox(height: 24),
              
              // Refund from IRCTC Input
              _buildRefundFromIRCTCSection(),
              const SizedBox(height: 24),
              
              // Profit/Loss Preview
              _buildProfitLossPreview(),
              
              const SizedBox(height: 24),
              
              // Notes Input
              _buildNotesSection(),
              const SizedBox(height: 32),
              
              // Cancel Button
              _buildCancelButton(),
              
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildTicketInfoCard(DateFormat dateFormat) {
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
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.confirmation_number,
                  color: AppDesignSystem.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.ticket.pnrNumber,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.ticket.customerName,
                      style: TextStyle(
                        color: AppDesignSystem.darkTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                status: widget.ticket.status,
              ),
            ],
          ),
          const Divider(height: 32),
          _buildInfoRow(
            Icons.train,
            'Route',
            '${widget.ticket.fromStation} → ${widget.ticket.toStation}',
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.calendar_today,
            'Travel Date',
            dateFormat.format(widget.ticket.travelDate),
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.schedule,
            'Time',
            widget.ticket.travelTime,
          ),
          if (widget.ticket.passengers.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.people,
              'Passengers',
              widget.ticket.passengerNamesDisplay,
            ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppDesignSystem.darkTextTertiary),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: TextStyle(color: AppDesignSystem.darkTextTertiary),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
  
  Widget _buildFinancialSummaryCard(NumberFormat currencyFormat) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppDesignSystem.darkSurfaceElevated,
            AppDesignSystem.darkCard,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppDesignSystem.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Financial Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildFinancialRow(
            'Ticket Price (Wallet Cost)',
            currencyFormat.format(widget.ticket.costPrice),
            AppDesignSystem.darkTextPrimary,
          ),
          _buildFinancialRow(
            'Customer Paid',
            currencyFormat.format(widget.ticket.paid),
            AppDesignSystem.success,
          ),
          _buildFinancialRow(
            'Pending Amount',
            currencyFormat.format(widget.ticket.pendingAmount),
            widget.ticket.pendingAmount > 0 
                ? AppDesignSystem.warning 
                : AppDesignSystem.success,
          ),
          if (widget.ticket.hasProfit) ...[
            const Divider(height: 24),
            _buildFinancialRow(
              'Current Profit',
              currencyFormat.format(widget.ticket.profit),
              AppDesignSystem.profit,
              isBold: true,
            ),
          ],
          const Divider(height: 24),
          _buildFinancialRow(
            'Cancellation Fee (10%)',
            currencyFormat.format(_cancellationFee),
            AppDesignSystem.warning,
          ),
          _buildFinancialRow(
            'Net Refund After Fee',
            currencyFormat.format(widget.ticket.paid - _cancellationFee),
            AppDesignSystem.darkTextPrimary,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppDesignSystem.darkSurfaceElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cancellation Formula:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppDesignSystem.darkTextSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'profit = netRevenue - netCost\nwhere netRevenue = customerPaid - refundToCustomer\nand netCost = costPrice - refundFromIRCTC',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppDesignSystem.darkTextTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFinancialRow(String label, String value, Color valueColor, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppDesignSystem.darkTextSecondary,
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
  
  Widget _buildRefundToCustomerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Refund to Customer',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppDesignSystem.error.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'OUTFLOW',
                style: TextStyle(
                  fontSize: 10,
                  color: AppDesignSystem.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Enter the amount to be refunded to the customer',
          style: TextStyle(
            color: AppDesignSystem.darkTextTertiary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _refundToCustomerController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            prefixText: '₹ ',
            prefixStyle: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppDesignSystem.error,
            ),
            hintText: '0.00',
            filled: true,
            fillColor: AppDesignSystem.darkSurfaceElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.darkBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.error, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.error),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter refund amount';
            }
            final amount = double.tryParse(value);
            if (amount == null) {
              return 'Please enter a valid amount';
            }
            if (amount < 0) {
              return 'Amount cannot be negative';
            }
            // STEP 5 FIX: Validate refund <= total paid
            if (amount > widget.ticket.paid) {
              return 'Refund cannot exceed total paid (₹${widget.ticket.paid.toStringAsFixed(2)})';
            }
            return null;
          },
          onChanged: (_) => _updatePreview(),
        ),
        const SizedBox(height: 12),
        // Quick amount buttons (with fee-adjusted options)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildQuickAmountButton(_refundToCustomerController, 0),
            _buildQuickAmountButton(_refundToCustomerController, widget.ticket.paid * 0.5),
            _buildQuickAmountButton(_refundToCustomerController, widget.ticket.paid),
          ],
        ),
        const SizedBox(height: 8),
        // Auto-calculate IRCTC refund button
        ActionChip(
          label: const Text('Auto-calculate IRCTC (after fee)', style: TextStyle(fontSize: 11)),
          onPressed: () => _applyQuickAmountWithFee(1.0),
          backgroundColor: AppDesignSystem.primary.withValues(alpha: 0.2),
          side: BorderSide(color: AppDesignSystem.primary),
        ),
      ],
    );
  }
  
  Widget _buildRefundFromIRCTCSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Refund from IRCTC',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppDesignSystem.success.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'INFLOW',
                style: TextStyle(
                  fontSize: 10,
                  color: AppDesignSystem.success,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Amount received from IRCTC for this cancellation (adds to wallet)',
          style: TextStyle(
            color: AppDesignSystem.darkTextTertiary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _refundFromIRCTCController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            prefixText: '₹ ',
            prefixStyle: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppDesignSystem.success,
            ),
            hintText: '0.00',
            filled: true,
            fillColor: AppDesignSystem.darkSurfaceElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.darkBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.success, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.error),
            ),
          ),
          onChanged: (_) => _updatePreview(),
        ),
        const SizedBox(height: 8),
        // Wallet balance info
        if (widget.ticket.bookingId.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet,
                  size: 16,
                  color: AppDesignSystem.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'This amount will be added to wallet balance',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppDesignSystem.primary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
  
  Widget _buildQuickAmountButton(TextEditingController controller, double amount) {
    final label = amount == 0 
        ? 'No Refund' 
        : amount == widget.ticket.paid 
            ? 'Full Paid' 
            : '50%';
    
    return ActionChip(
      label: Text(
        '₹${amount.toStringAsFixed(0)} ($label)',
        style: const TextStyle(fontSize: 12),
      ),
      onPressed: () {
        controller.text = amount.toStringAsFixed(2);
        _updatePreview();
      },
      backgroundColor: AppDesignSystem.darkSurfaceElevated,
      side: BorderSide(color: AppDesignSystem.darkBorder),
    );
  }
  
  Widget _buildProfitLossPreview() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: _isProfit
            ? AppDesignSystem.profitGradient
            : AppDesignSystem.errorGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (_isProfit 
                ? AppDesignSystem.profit 
                : AppDesignSystem.error).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isProfit ? Icons.trending_up : Icons.trending_down,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                _isProfit ? 'PROFIT' : 'LOSS',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹${_previewProfit.abs().toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _buildProfitExplanation(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
  
  String _buildProfitExplanation() {
    final refundToCustomer = double.tryParse(_refundToCustomerController.text) ?? 0;
    final refundFromIRCTC = double.tryParse(_refundFromIRCTCController.text) ?? 0;
    
    if (_isProfit) {
      return 'You keep ₹${_previewProfit.abs().toStringAsFixed(2)} from the refund';
    } else {
      return 'You lose ₹${_previewProfit.abs().toStringAsFixed(2)} on this refund';
    }
  }
  
  Widget _buildNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cancellation Notes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Add notes about the cancellation (optional)',
            filled: true,
            fillColor: AppDesignSystem.darkSurfaceElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.darkBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppDesignSystem.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildCancelButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isProcessing ? null : _processCancellation,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppDesignSystem.error,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
        ),
        child: _isProcessing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cancel_outlined, size: 24),
                  SizedBox(width: 12),
                  Text(
                    'Cancel Ticket',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
