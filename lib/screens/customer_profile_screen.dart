import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_text_field.dart';

class CustomerProfileScreen extends StatefulWidget {
  final String customerId;

  const CustomerProfileScreen({super.key, required this.customerId});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  PaymentMethod _selectedMethod = PaymentMethod.cash;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showPaymentModal(BuildContext context, Customer customer) {
    _amountController.text = customer.totalPending > 0
        ? customer.totalPending.toStringAsFixed(0)
        : '';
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
                  color: AppTheme.darkSurface.withValues(alpha: 0.9),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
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
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade400,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),

                    // Amount Field
                    GlassTextField(
                      controller: _amountController,
                      labelText: 'Amount (₹)',
                      prefixIcon: Icons.currency_rupee,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Method Options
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
                        _buildMethodOption(
                          'Cash',
                          PaymentMethod.cash,
                          setModalState,
                        ),
                        const SizedBox(width: 8),
                        _buildMethodOption(
                          'UPI',
                          PaymentMethod.upi,
                          setModalState,
                        ),
                        const SizedBox(width: 8),
                        _buildMethodOption(
                          'Bank',
                          PaymentMethod.bank,
                          setModalState,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Notes Field
                    GlassTextField(
                      controller: _notesController,
                      labelText: 'Notes (Optional)',
                      prefixIcon: Icons.note_alt_outlined,
                    ),
                    const SizedBox(height: 32),

                    // Submit Button
                    ElevatedButton(
                      onPressed: _isProcessing
                          ? null
                          : () => _processPayment(context),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        backgroundColor: AppTheme.primaryColor,
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Confirm Payment',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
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

  Widget _buildMethodOption(
    String title,
    PaymentMethod method,
    StateSetter setModalState,
  ) {
    final isSelected = _selectedMethod == method;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setModalState(() {
            _selectedMethod = method;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryColor.withValues(alpha: 0.2)
                : AppTheme.darkCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryColor
                  : Colors.white.withValues(alpha: 0.05),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected
                    ? AppTheme.primaryLight
                    : Colors.grey.shade400,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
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
        const SnackBar(
          content: Text('Please enter a valid amount greater than 0'),
        ),
      );
      return;
    }

    final provider = context.read<AppProvider>();
    final customer = provider.getCustomerById(widget.customerId);

    if (customer == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Customer not found')));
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

    // Allow overpayment - if payment exceeds pending, it's recorded as profit

    setState(() {
      _isProcessing = true;
    });

    try {
      final provider = context.read<AppProvider>();
      await provider.processKhataPayment(
        customerId: widget.customerId,
        amount: amount,
        method: _selectedMethod,
        notes: _notesController.text.trim(),
      );

      if (context.mounted) {
        Navigator.pop(context); // close bottom sheet
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '₹${amount.toStringAsFixed(0)} Payment received & allocated!',
            ),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final customer = provider.getCustomerById(widget.customerId);

        if (customer == null) {
          return const Scaffold(
            body: Center(child: Text('Customer not found')),
          );
        }

        final tickets = provider.getTicketsByCustomerId(customer.id);
        final activeTickets = tickets
            .where((t) => t.status != TicketStatus.cancelled)
            .toList();

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          body: SafeArea(
            top: false,
            child: DefaultTabController(
              length: 2,
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                    sliver: SliverAppBar(
                      expandedHeight: 320.0,
                      pinned: true,
                      floating: false,
                      snap: false,
                      backgroundColor: AppTheme.darkBackground,
                      foregroundColor: Colors.white,
                      actions: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () {},
                        ),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        background: _buildHeaderCard(customer),
                        title: Text(
                          customer.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        titlePadding: const EdgeInsets.only(
                          left: 56,
                          bottom: 12,
                        ),
                        collapseMode: CollapseMode.parallax,
                      ),
                      bottom: TabBar(
                        controller: _tabController,
                        indicatorColor: AppTheme.primaryColor,
                        labelColor: AppTheme.primaryLight,
                        unselectedLabelColor: Colors.grey,
                        tabs: const [
                          Tab(text: 'Active Tickets'),
                          Tab(text: 'Khata Ledger'),
                        ],
                      ),
                    ),
                  ),
                ],
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildActiveTicketsTab(activeTickets),
                    _buildLedgerTab(provider),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FloatingActionButton.extended(
                onPressed: () => _showPaymentModal(context, customer),
                backgroundColor: AppTheme.primaryColor,
                elevation: 8,
                icon: const Icon(Icons.payments_outlined),
                label: const Text(
                  'Receive Payment',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderCard(Customer customer) {
    final isCredit = customer.totalPending < 0;
    final absPending = customer.totalPending.abs();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GlassCard(
        child: Column(
          children: [
            Text(
              isCredit ? 'Advance Credit Balance' : 'Total Pending Balance',
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '₹${absPending.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: isCredit ? AppTheme.profitColor : AppTheme.errorColor,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 16),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatColumn(
                  'Total Bookings',
                  '₹${customer.totalTicketAmount.toStringAsFixed(0)}',
                  Colors.white,
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                _buildStatColumn(
                  'Total Paid',
                  '₹${customer.totalPaid.toStringAsFixed(0)}',
                  AppTheme.primaryLight,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildActiveTicketsTab(List<Ticket> tickets) {
    if (tickets.isEmpty) {
      return Builder(
        builder: (BuildContext context) {
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverOverlapInjector(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                  context,
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'No active tickets found.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
              ),
            ],
          );
        },
      );
    }
    return Builder(
      builder: (BuildContext context) {
        return CustomScrollView(
          key: const PageStorageKey('active_tickets_tab'),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            ),
            SliverPadding(
              padding: const EdgeInsets.only(
                top: 16.0,
                bottom: 140.0,
                left: 16.0,
                right: 16.0,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final ticket = tickets[index];
                  final pendingAmt = ticket.pendingAmount;
                  final isPaid = pendingAmt <= 0;

                  return Card(
                    color: AppTheme.darkCard,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        ticket.pnrNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Text(
                            '${ticket.fromStation} → ${ticket.toStation}',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Cost: ₹${ticket.totalAmount.toStringAsFixed(0)}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            isPaid ? 'PAID' : 'PENDING',
                            style: TextStyle(
                              color: isPaid
                                  ? AppTheme.profitColor
                                  : AppTheme.warningColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isPaid ? '₹0' : '₹${pendingAmt.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: isPaid ? Colors.grey : AppTheme.errorColor,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }, childCount: tickets.length),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLedgerTab(AppProvider provider) {
    return FutureBuilder<List<AppTransaction>>(
      future: provider.getCustomerTransactions(widget.customerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Builder(
            builder: (BuildContext context) {
              return CustomScrollView(
                slivers: [
                  SliverOverlapInjector(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                  ),
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              );
            },
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Builder(
            builder: (BuildContext context) {
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverOverlapInjector(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'No ledger history recorded.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        }

        final txs = snapshot.data!;

        return Builder(
          builder: (BuildContext context) {
            return CustomScrollView(
              key: const PageStorageKey('khata_ledger_tab'),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverOverlapInjector(
                  handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                    context,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.only(
                    top: 16.0,
                    bottom: 140.0,
                    left: 16.0,
                    right: 16.0,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final tx = txs[index];
                      final isCredit = tx.type == TransactionType.payment;
                      final isRefund = tx.type == TransactionType.refund;
                      final isDebt = tx.type == TransactionType.ticket;

                      IconData txIcon;
                      Color txColor;
                      String sign = '';

                      if (isCredit) {
                        txIcon = Icons.arrow_downward_rounded;
                        txColor = AppTheme.successColor;
                        sign = '+';
                      } else if (isRefund) {
                        txIcon = Icons.refresh_rounded;
                        txColor = AppTheme.warningColor;
                        sign = '-';
                      } else {
                        txIcon = Icons.train_outlined;
                        txColor = AppTheme.errorColor;
                        sign = '-';
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.darkCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.05),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: txColor.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(txIcon, color: txColor, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.note ??
                                        (isCredit
                                            ? 'Payment Received'
                                            : isDebt
                                            ? 'Ticket Booked'
                                            : 'Refund Issued'),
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
                                    '${tx.date.day}/${tx.date.month}/${tx.date.year} • ${tx.date.hour}:${tx.date.minute.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$sign₹${tx.amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: txColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      );
                    }, childCount: txs.length),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
