import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/saas_theme.dart';
import '../widgets/saas_components.dart';
import '../widgets/saas_inputs.dart';
import '../models/models.dart';

/// Redesigned Cancellation Screen - SaaS Style
class SaaSCancellationScreen extends StatefulWidget {
  final Ticket ticket;
  
  const SaaSCancellationScreen({super.key, required this.ticket});

  @override
  State<SaaSCancellationScreen> createState() => _SaaSCancellationScreenState();
}

class _SaaSCancellationScreenState extends State<SaaSCancellationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _refundCustomerController = TextEditingController();
  final _refundIRCTCController = TextEditingController();
  final _notesController = TextEditingController();
  
  bool _isProcessing = false;
  double _cancellationFee = 0;
  double _netRefund = 0;
  double _profitLoss = 0;
  bool _isProfit = true;

  @override
  void initState() {
    super.initState();
    // Default values
    _refundCustomerController.text = widget.ticket.paid.toStringAsFixed(2);
    _refundIRCTCController.text = widget.ticket.paid.toStringAsFixed(2);
    _calculateCancellation();
  }

  @override
  void dispose() {
    _refundCustomerController.dispose();
    _refundIRCTCController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _calculateCancellation() {
    final refundToCustomer = double.tryParse(_refundCustomerController.text) ?? 0;
    final refundFromIRCTC = double.tryParse(_refundIRCTCController.text) ?? 0;
    
    // Default 10% cancellation fee on selling price
    setState(() {
      _cancellationFee = widget.ticket.price * 0.10;
      _netRefund = (refundToCustomer - _cancellationFee).clamp(0, double.infinity);
      _profitLoss = widget.ticket.paid - widget.ticket.price - refundToCustomer + refundFromIRCTC;
      _isProfit = _profitLoss >= 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaaSTheme.background,
      appBar: AppBar(
        title: const Text('Cancel Ticket'),
        backgroundColor: SaaSTheme.error.withValues(alpha: 0.1),
        foregroundColor: SaaSTheme.error,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(SaaSTheme.spaceMd),
          children: [
            // Ticket Info Card
            _buildTicketInfoCard(),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Financial Summary
            _buildFinancialSummary(),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Refund to Customer
            _buildRefundSection(
              title: 'Refund to Customer',
              subtitle: 'Amount to be refunded to the customer',
              controller: _refundCustomerController,
              isCredit: false,
              color: SaaSTheme.error,
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Refund from IRCTC
            _buildRefundSection(
              title: 'Refund from IRCTC',
              subtitle: 'Amount received from railway (adds to wallet)',
              controller: _refundIRCTCController,
              isCredit: true,
              color: SaaSTheme.success,
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Cancellation Fee Display
            _buildFeeBreakdown(),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Profit/Loss Preview
            _buildProfitLossPreview(),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Notes
            SaaSInputField(
              label: 'Cancellation Notes',
              controller: _notesController,
              hint: 'Add reason for cancellation...',
              maxLines: 3,
            ),
            
            const SizedBox(height: SaaSTheme.spaceXl),
            
            // Confirm Button
            SaaSButton(
              label: 'Confirm Cancellation',
              isExpanded: true,
              variant: ButtonVariant.destructive,
              icon: Icons.cancel,
              isLoading: _isProcessing,
              onPressed: _showConfirmationDialog,
            ),
            
            const SizedBox(height: SaaSTheme.spaceXl),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketInfoCard() {
    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.error.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const InitialsAvatar(name: '', size: 40, backgroundColor: SaaSTheme.error),
              const SizedBox(width: SaaSTheme.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.ticket.customerName,
                      style: SaaSTheme.subheading,
                    ),
                    Text(
                      widget.ticket.pnrNumber,
                      style: SaaSTheme.caption,
                    ),
                  ],
                ),
              ),
              const StatusBadge(
                label: 'Booked',
                color: SaaSTheme.success,
              ),
            ],
          ),
          const Divider(height: SaaSTheme.spaceLg),
          Row(
            children: [
              _buildInfoItem(Icons.route, 'Route', '${widget.ticket.fromStation} → ${widget.ticket.toStation}'),
              const SizedBox(width: SaaSTheme.spaceMd),
              _buildInfoItem(Icons.calendar_today, 'Date', '${widget.ticket.travelDate.day}/${widget.ticket.travelDate.month}/${widget.ticket.travelDate.year}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: SaaSTheme.textSecondary),
          const SizedBox(width: SaaSTheme.spaceXs),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: SaaSTheme.caption),
              Text(value, style: SaaSTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialSummary() {
    return SaaSCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(SaaSTheme.spaceSm),
                decoration: BoxDecoration(
                  color: SaaSTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
                ),
                child: const Icon(Icons.receipt_long, size: 20, color: SaaSTheme.primary),
              ),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text('Financial Summary', style: SaaSTheme.subheading),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          _buildSummaryRow('Selling Price', '₹${widget.ticket.paid.toStringAsFixed(0)}', SaaSTheme.textPrimary),
          _buildSummaryRow('Cost Price', '₹${widget.ticket.price.toStringAsFixed(0)}', SaaSTheme.textSecondary),
          const Divider(),
          _buildSummaryRow(
            'Current Profit',
            '₹${(widget.ticket.paid - widget.ticket.price).toStringAsFixed(0)}',
            widget.ticket.paid >= widget.ticket.price ? SaaSTheme.success : SaaSTheme.error,
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SaaSTheme.spaceXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: SaaSTheme.bodyMedium),
          Text(
            value,
            style: isBold 
                ? SaaSTheme.numberMedium.copyWith(color: valueColor)
                : SaaSTheme.bodyMedium.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }

  Widget _buildRefundSection({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required bool isCredit,
    required Color color,
  }) {
    return SaaSCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: SaaSTheme.subheading),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isCredit ? 'INFLOW' : 'OUTFLOW',
                  style: SaaSTheme.caption.copyWith(color: color, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceXs),
          Text(subtitle, style: SaaSTheme.bodySmall),
          const SizedBox(height: SaaSTheme.spaceMd),
          TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            style: SaaSTheme.numberMedium,
            decoration: InputDecoration(
              prefixText: '₹ ',
              prefixStyle: SaaSTheme.numberMedium.copyWith(color: color),
              filled: true,
              fillColor: SaaSTheme.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                borderSide: BorderSide(color: color),
              ),
            ),
            onChanged: (_) => _calculateCancellation(),
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          // Quick buttons
          Wrap(
            spacing: SaaSTheme.spaceSm,
            children: [
              _buildQuickAmountButton(controller, 0),
              _buildQuickAmountButton(controller, widget.ticket.paid * 0.5),
              _buildQuickAmountButton(controller, widget.ticket.paid),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAmountButton(TextEditingController controller, double amount) {
    final label = amount == 0 
        ? 'No Refund' 
        : amount == widget.ticket.paid 
            ? 'Full' 
            : '50%';
    
    return ActionChip(
      label: Text('₹${amount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12)),
      onPressed: () {
        controller.text = amount.toStringAsFixed(2);
        _calculateCancellation();
      },
    );
  }

  Widget _buildFeeBreakdown() {
    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        border: Border.all(color: SaaSTheme.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, size: 20, color: SaaSTheme.warning),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text('Cancellation Fee (10%)', style: SaaSTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('₹${_cancellationFee.toStringAsFixed(0)}', style: SaaSTheme.numberMedium.copyWith(color: SaaSTheme.warning)),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Net Refund After Fee', style: SaaSTheme.bodySmall),
              Text('₹${_netRefund.toStringAsFixed(0)}', style: SaaSTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfitLossPreview() {
    return AnimatedContainer(
      duration: SaaSTheme.animationNormal,
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        gradient: _isProfit ? SaaSTheme.successGradient : SaaSTheme.errorGradient,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: (_isProfit ? SaaSTheme.success : SaaSTheme.error).withValues(alpha: 0.3),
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
                size: 24,
              ),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(
                _isProfit ? 'PROFIT' : 'LOSS',
                style: SaaSTheme.subheading.copyWith(color: Colors.white, letterSpacing: 1.2),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          Text(
            '₹${_profitLoss.abs().toStringAsFixed(0)}',
            style: SaaSTheme.headingLarge.copyWith(color: Colors.white),
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _isProfit 
                  ? 'You keep ₹${_profitLoss.abs().toStringAsFixed(0)} from refund'
                  : 'You lose ₹${_profitLoss.abs().toStringAsFixed(0)} on this cancellation',
              style: SaaSTheme.caption.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: SaaSTheme.error),
            const SizedBox(width: SaaSTheme.spaceSm),
            const Text('Confirm Cancellation'),
          ],
        ),
        content: const Text(
          'Are you sure you want to cancel this ticket? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SaaSTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              _processCancellation();
            },
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _processCancellation() async {
    setState(() => _isProcessing = true);
    
    try {
      final refundToCustomer = double.tryParse(_refundCustomerController.text) ?? 0;
      final refundFromIRCTC = double.tryParse(_refundIRCTCController.text) ?? 0;
      
      await context.read<AppProvider>().cancelTicket(
        widget.ticket.id,
        refundToCustomer,
      );
      
      if (mounted) {
        showSaaSToast(
          context, 
          'Ticket cancelled successfully. ${_isProfit ? "Profit" : "Loss"}: ₹${_profitLoss.abs().toStringAsFixed(0)}',
          _isProfit ? ToastType.success : ToastType.warning,
        );
        Navigator.pop(context);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        showSaaSToast(context, 'Failed to cancel ticket: $e', ToastType.error);
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
}