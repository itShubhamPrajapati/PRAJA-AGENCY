import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/app_design_system.dart';
import '../utils/haptic_util.dart';
import '../utils/formatters.dart';
import '../widgets/profile_row.dart';
import 'add_customer_screen.dart';

class PremiumCustomerProfileScreen extends StatefulWidget {
  final String customerId;

  const PremiumCustomerProfileScreen({
    super.key,
    required this.customerId,
  });

  @override
  State<PremiumCustomerProfileScreen> createState() => _PremiumCustomerProfileScreenState();
}

class _PremiumCustomerProfileScreenState extends State<PremiumCustomerProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  PaymentMethod _selectedMethod = PaymentMethod.cash;
  bool _isProcessing = false;
  Ticket? _lockedTicket; // For ticket-specific payment

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showPaymentModal(BuildContext context, Customer customer) {
    _amountController.text = customer.totalPending > 0 ? customer.totalPending.toStringAsFixed(0) : '';
    _notesController.clear();
    _selectedMethod = PaymentMethod.cash;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  left: 24,
                  right: 24,
                  top: 24,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.darkSurface.withValues(alpha: 0.95),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Text(
                      'Receive Payment',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Auto-allocates to oldest pending tickets',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    _buildPremiumTextField(
                      controller: _amountController,
                      label: 'Amount (₹)',
                      icon: Icons.currency_rupee,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildMethodOption('Cash', PaymentMethod.cash, setModalState),
                        const SizedBox(width: 8),
                        _buildMethodOption('UPI', PaymentMethod.upi, setModalState),
                        const SizedBox(width: 8),
                        _buildMethodOption('Bank', PaymentMethod.bank, setModalState),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildPremiumTextField(
                      controller: _notesController,
                      label: 'Notes (Optional)',
                      icon: Icons.note_alt_outlined,
                    ),
                    const SizedBox(height: 32),
                    _buildReceivePaymentButton(context),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPremiumTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey[800]!.withValues(alpha: 0.3)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: Icon(icon, color: Colors.grey[400]),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildMethodOption(String title, PaymentMethod method, StateSetter setModalState) {
    final isSelected = _selectedMethod == method;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticUtil.light();
          setModalState(() => _selectedMethod = method);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.primaryGradient : null,
            color: isSelected ? null : AppTheme.darkCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.transparent : Colors.grey[700]!.withValues(alpha: 0.3),
            ),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[400],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceivePaymentButton(BuildContext context) {
    return GestureDetector(
      onTap: _isProcessing ? null : () => _processPayment(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: _isProcessing ? null : AppTheme.primaryGradient,
          color: _isProcessing ? Colors.grey[700] : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: _isProcessing ? null : [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: _isProcessing
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.payments, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Confirm Payment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _processPayment(BuildContext context) async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) return;

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    final provider = context.read<AppProvider>();
    final customer = provider.getCustomerById(widget.customerId);
    
    if (customer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer not found')),
      );
      return;
    }

    if (customer.totalPending <= 0 && amount <= customer.totalPending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pending amount'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // Allow overpayment - if payment exceeds pending, update sellingPrice
    // This ensures excess payment is recorded as profit
    
    setState(() => _isProcessing = true);

    try {
      final provider = context.read<AppProvider>();
      await provider.processKhataPayment(
        customerId: widget.customerId,
        amount: amount,
        method: _selectedMethod,
        notes: _notesController.text.trim(),
      );

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₹${amount.toStringAsFixed(0)} Payment received!'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showTicketPaymentDialog(Ticket ticket) {
    _lockedTicket = ticket;
    final pendingAmt = ticket.sellingPrice - ticket.amountPaid;
    _amountController.text = pendingAmt > 0 ? pendingAmt.toStringAsFixed(0) : '';
    _notesController.clear();
    _selectedMethod = PaymentMethod.cash;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  left: 24,
                  right: 24,
                  top: 24,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.darkSurface.withValues(alpha: 0.95),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'Payment for ${ticket.pnrNumber}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ticket.fromStation} → ${ticket.toStation}',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
                    ),
                    const SizedBox(height: 24),
                    _buildPremiumTextField(
                      controller: _amountController,
                      label: 'Amount (₹)',
                      icon: Icons.currency_rupee,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildMethodOption('Cash', PaymentMethod.cash, setModalState),
                        const SizedBox(width: 8),
                        _buildMethodOption('UPI', PaymentMethod.upi, setModalState),
                        const SizedBox(width: 8),
                        _buildMethodOption('Bank', PaymentMethod.bank, setModalState),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildPremiumTextField(
                      controller: _notesController,
                      label: 'Notes (Optional)',
                      icon: Icons.note_alt_outlined,
                    ),
                    const SizedBox(height: 32),
                    _buildTicketPaymentButton(context, ticket),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() => _lockedTicket = null);
  }

  Widget _buildTicketPaymentButton(BuildContext context, Ticket ticket) {
    return GestureDetector(
      onTap: _isProcessing ? null : () => _processTicketPayment(context, ticket),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: _isProcessing ? null : AppTheme.primaryGradient,
          color: _isProcessing ? Colors.grey[700] : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: _isProcessing ? null : [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: _isProcessing
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.payments, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Confirm Payment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _processTicketPayment(BuildContext context, Ticket ticket) async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) return;

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final provider = context.read<AppProvider>();
      await provider.addPayment(
        Payment(
          ticketId: ticket.id,
          customerId: ticket.customerId,
          paymentType: PaymentType.payment,
          method: _selectedMethod,
          amount: amount,
          notes: _notesController.text.trim().isEmpty 
              ? 'Direct ticket payment' 
              : _notesController.text.trim(),
          paymentDate: DateTime.now(),
        ),
      );

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₹${amount.toStringAsFixed(0)} Payment received!'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final customer = provider.getCustomerById(widget.customerId);
        
        if (customer == null) {
          return const Scaffold(
            backgroundColor: AppTheme.darkBackground,
            body: Center(child: Text('Customer not found', style: TextStyle(color: Colors.white))),
          );
        }

        final tickets = provider.getTicketsByCustomerId(customer.id);
        final activeTickets = tickets.where((t) => t.status != TicketStatus.cancelled).toList();
        final ticketCount = tickets.length;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: _buildAppBar(customer),
          body: Column(
            children: [
              _buildHeaderSection(customer, ticketCount),
              const SizedBox(height: 16),
              _buildPremiumTabs(activeTickets.length, provider),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildActiveTicketsTab(activeTickets),
                    _buildLedgerTab(provider),
                    _buildProfileTab(customer),
                  ],
                ),
              ),
            ],
          ),
          bottomSheet: _buildReceivePaymentSheet(context, customer),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(Customer customer) {
    return AppBar(
      backgroundColor: AppTheme.darkBackground,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.darkCard,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
          ),
          onPressed: () => _navigateToEditCustomer(customer),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeaderSection(Customer customer, int ticketCount) {
    final isCredit = customer.totalPending < 0;
    final absPending = customer.totalPending.abs();
    final isSettled = customer.totalPending <= 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isSettled
              ? [AppTheme.successColor.withValues(alpha: 0.15), AppTheme.darkCard]
              : [AppTheme.warningColor.withValues(alpha: 0.15), AppTheme.darkCard],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isSettled ? AppTheme.successColor : AppTheme.warningColor).withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: (isSettled ? AppTheme.successColor : AppTheme.warningColor).withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    customer.name.isNotEmpty
                        ? customer.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      style: AppTypography.headingSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (customer.phoneNumber.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.phone, size: 12, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text(
                            customer.phoneNumber,
                            style: TextStyle(color: Colors.grey[400], fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (isSettled ? AppTheme.successColor : AppTheme.warningColor).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (isSettled ? AppTheme.successColor : AppTheme.warningColor).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSettled ? Icons.check_circle : Icons.schedule,
                      size: 14,
                      color: isSettled ? AppTheme.successColor : AppTheme.warningColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isSettled ? 'Settled' : 'Pending',
                      style: TextStyle(
                        color: isSettled ? AppTheme.successColor : AppTheme.warningColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          const SizedBox(height: 20),
          Text(
            isCredit ? 'Advance Credit' : 'Total Pending',
            style: TextStyle(color: Colors.grey[400], fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${absPending.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: isSettled ? AppTheme.successColor : AppTheme.warningColor,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  icon: Icons.confirmation_number,
                  value: '$ticketCount',
                  label: 'Total Bookings',
                  color: AppTheme.primaryColor,
                ),
              ),
              Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.1)),
              Expanded(
                child: _buildStatItem(
                  icon: Icons.currency_rupee,
                  value: CurrencyFormatter.formatCurrencyNoDecimals(customer.totalPaid),
                  label: 'Total Paid',
                  color: AppTheme.successColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: Colors.grey[400], fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildPremiumTabs(int activeTicketCount, AppProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey[400],
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        tabs: [
          Tab(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Active Tickets'),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$activeTicketCount',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Tab(text: 'Khata Ledger'),
          const Tab(text: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildActiveTicketsTab(List<Ticket> tickets) {
    if (tickets.isEmpty) {
      return _buildPremiumEmptyState(
        icon: Icons.confirmation_number_outlined,
        title: 'No Active Tickets',
        subtitle: 'All transactions for this customer will appear here',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tickets.length,
      itemBuilder: (context, index) {
        final ticket = tickets[index];
        final pendingAmt = ticket.pendingAmount;
        final isPaid = pendingAmt <= 0;

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 100 + (index * 50)),
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: child,
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.darkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isPaid
                    ? AppTheme.successColor.withValues(alpha: 0.2)
                    : AppTheme.warningColor.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.confirmation_number,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.pnrNumber.isNotEmpty ? ticket.pnrNumber : 'Ticket #${ticket.id.substring(0, 6)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ticket.fromStation} → ${ticket.toStation}',
                        style: TextStyle(color: Colors.grey[400], fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Cost: ${CurrencyFormatter.formatCurrency(ticket.totalAmount)}',
                        style: TextStyle(color: Colors.grey[500], fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isPaid ? AppTheme.successColor : AppTheme.warningColor).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isPaid ? 'PAID' : 'PENDING',
                        style: TextStyle(
                          color: isPaid ? AppTheme.successColor : AppTheme.warningColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isPaid ? '₹0' : CurrencyFormatter.formatCurrency(pendingAmt),
                      style: TextStyle(
                        color: isPaid ? Colors.grey[400] : AppTheme.warningColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!isPaid) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _showTicketPaymentDialog(ticket),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.successColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppTheme.successColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.payments, color: AppTheme.successColor, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                'Receive',
                                style: TextStyle(
                                  color: AppTheme.successColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLedgerTab(AppProvider provider) {
    return FutureBuilder<List<LedgerEntry>>(
      future: provider.getLedgerEntriesByCustomerId(widget.customerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildPremiumEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No Ledger History',
            subtitle: 'All activities for this customer will appear here',
          );
        }

        final entries = snapshot.data!;
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            final isCredit = entry.type == LedgerType.credit;

            IconData txIcon;
            Color txColor;
            String sign = '';

            if (isCredit) {
              txIcon = Icons.arrow_downward_rounded;
              txColor = AppTheme.successColor;
              sign = '+';
            } else {
              txIcon = Icons.arrow_upward_rounded;
              txColor = AppTheme.errorColor;
              sign = '-';
            }

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 100 + (index * 50)),
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: txColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(txIcon, color: txColor, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.description ?? (isCredit ? 'Payment Received' : 'Refund Issued'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMM yyyy • hh:mm a').format(entry.date),
                            style: TextStyle(color: Colors.grey[500], fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$sign₹${entry.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: txColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPremiumEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: Colors.grey[500]),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: AppTypography.subheadingSmall.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[400], fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceivePaymentSheet(BuildContext context, Customer customer) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: GestureDetector(
          onTap: () => _showPaymentModal(context, customer),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.payments, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  customer.totalPending > 0 
                      ? 'Receive Payment (₹${customer.totalPending.toStringAsFixed(0)})'
                      : 'Receive Payment',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToEditCustomer(Customer customer) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddCustomerScreen(customer: customer),
      ),
    );

    if (result == true && mounted) {
      setState(() {});
    }
  }

  Widget _buildProfileTab(Customer customer) {
    final email = customer.email?.trim() ?? '';
    final aadhar = customer.aadharNumber?.trim() ?? '';
    final customerType = customer.customerType?.trim() ?? '';
    final notes = customer.notes.trim();
    
    final hasEmail = email.isNotEmpty;
    final hasAadhar = aadhar.isNotEmpty;
    final hasDob = customer.dateOfBirth != null;
    final hasCustomerType = customerType.isNotEmpty;
    final hasNotes = notes.isNotEmpty;
    final hasAnyDetail = hasEmail || hasAadhar || hasDob || hasCustomerType || hasNotes;

    if (!hasAnyDetail) {
      return _buildPremiumEmptyState(
        icon: Icons.person_outline,
        title: 'No Profile Details',
        subtitle: 'Add customer details to see them here',
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDesignSystem.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSection(
            title: 'Contact Information',
            icon: Icons.contact_mail_outlined,
            children: [
              if (hasEmail)
                ProfileRow(
                  label: 'Email',
                  value: customer.email,
                  icon: Icons.email_outlined,
                ),
              ProfileRow(
                label: 'Phone',
                value: customer.phoneNumber,
                icon: Icons.phone_outlined,
                showDivider: hasEmail,
              ),
            ],
          ),
          if (hasAadhar || hasDob || hasCustomerType)
            ProfileSection(
              title: 'Additional Details',
              icon: Icons.badge_outlined,
              children: [
                if (hasAadhar)
                  ProfileRow(
                    label: 'Aadhar Number',
                    value: customer.aadharNumber,
                    icon: Icons.badge_outlined,
                  ),
                if (hasDob)
                  ProfileRow(
                    label: 'Date of Birth',
                    value: DateFormat('dd MMM yyyy').format(customer.dateOfBirth!),
                    icon: Icons.cake_outlined,
                    showDivider: hasAadhar,
                  ),
                if (hasCustomerType)
                  ProfileRow(
                    label: 'Customer Type',
                    value: customer.customerType,
                    icon: Icons.star_outline,
                    showDivider: hasDob || hasAadhar,
                  ),
              ],
            ),
          if (hasNotes)
            ProfileSection(
              title: 'Notes',
              icon: Icons.note_outlined,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: AppDesignSystem.spacingMedium),
                  child: Text(
                    notes,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[300],
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}