import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/ticket_service.dart';
import '../widgets/widgets.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';
import '../utils/whatsapp_utils.dart';
import '../utils/formatters.dart';
import 'add_ticket_screen.dart';
import 'add_customer_screen.dart';
import 'ticket_cancellation_screen.dart';
import 'cancellation_calculator_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  List<Ticket> _searchResults = [];
  DateTime? _selectedFilterDate;
  TicketFilter _selectedFilter = TicketFilter.all;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // Animation: 500ms duration with easeOut curve
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().refreshDashboardStats();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  DashboardStats _calculateStats(AppProvider provider) {
    double totalEarning = 0.0;
    double realizedProfit = 0.0;
    double totalPending = 0.0;

    for (var ticket in provider.tickets) {
      bool isCancelled = ticket.status.toString().toLowerCase().contains('cancel');
      
      if (isCancelled) {
        double netRev = ticket.amountPaid - (ticket.cancellationData?.refundToCustomer ?? 0.0);
        double netCost = ticket.costPrice - (ticket.cancellationData?.refundFromIRCTC ?? 0.0);
        totalEarning += netRev;
        realizedProfit += (netRev - netCost);
      } else {
        totalEarning += ticket.amountPaid;
        if (ticket.amountPaid > ticket.costPrice) {
          realizedProfit += (ticket.amountPaid - ticket.costPrice);
        }
      }
    }

    for (var customer in provider.customers) {
      totalPending += customer.totalPending;
    }

    return DashboardStats(
      totalEarnings: totalEarning,
      totalPending: totalPending,
      totalProfit: realizedProfit,
      totalTickets: provider.tickets.where((t) => !t.status.toString().toLowerCase().contains('cancel')).length,
      completedTickets: provider.tickets.where((t) => t.isFullyPaid && !t.status.toString().toLowerCase().contains('cancel')).length,
      pendingTickets: provider.tickets.where((t) => t.hasPendingPayment && !t.status.toString().toLowerCase().contains('cancel')).length,
      cancelledTickets: provider.tickets.where((t) => t.status.toString().toLowerCase().contains('cancel')).length,
    );
  }

  Widget _buildModernSearchBar(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search tickets, customers...',
          hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
          prefixIcon: const Icon(
            Icons.search,
            color: AppTheme.primaryColor,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchResults = []);
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        onChanged: (value) {
          final provider = context.read<AppProvider>();
          _performSearch(value, provider);
          setState(() {});
        },
      ),
    );
  }

  void _performSearch(String query, AppProvider provider) {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    
    final lowerQuery = query.toLowerCase();
    final results = provider.tickets.where((ticket) {
      if (ticket.customerName.toLowerCase().contains(lowerQuery)) return true;
      if (ticket.pnrNumber.toLowerCase().contains(lowerQuery)) return true;
      if (ticket.bookingId.toLowerCase().contains(lowerQuery)) return true;
      final customer = provider.customers.where((c) => c.id == ticket.customerId).firstOrNull;
      if (customer != null && customer.phoneNumber.contains(query)) return true;
      return false;
    }).toList();
    
    setState(() => _searchResults = results);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        title: _isSearching
            ? _buildModernSearchBar(context)
            : const Text('Praja Agency',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                )),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              HapticUtil.light();
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchResults = [];
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.primaryColor),
            onPressed: () {
              HapticUtil.light();
              context.read<AppProvider>().refreshDashboardStats();
            },
          ),
          IconButton(
            icon: const Icon(Icons.calculate_outlined, color: AppTheme.primaryColor),
            tooltip: 'Cancellation Calculator',
            onPressed: () {
              HapticUtil.light();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CancellationCalculatorScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const ShimmerStatsGrid();
          }

          if (_isSearching && _searchController.text.isNotEmpty) {
            if (_searchResults.isEmpty) {
              return const EmptyState(
                icon: Icons.search_off,
                title: 'No Results Found',
                subtitle: 'Try a different search term',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                final ticket = _searchResults[index];
                return TicketCard(
                  ticket: ticket,
                  onTap: () => _showTicketDetails(ticket.id),
                );
              },
            );
          }

          return RefreshIndicator(
            onRefresh: () => provider.refreshDashboardStats(),
            color: AppTheme.primaryColor,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderSection(context),
                      const SizedBox(height: 24),
                      _buildSummaryCardsRow(provider),
                      const SizedBox(height: 16),
                      _buildFilterChips(),
                      const SizedBox(height: 16),
                      CalendarTimeline(
                        onDateSelected: (date) {
                          setState(() {
                            _selectedFilterDate = date;
                          });
                        },
                      ),
                      const SizedBox(height: 24),
                      _buildQuickActionsRow(context),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: _buildQuickActionFAB(context),
    );
  }

  Widget _buildHeaderSection(BuildContext context) {
    final now = DateTime.now();
    final hour = now.hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }
    
    final dateFormat = DateFormat('EEEE, MMMM d');
    final formattedDate = dateFormat.format(now);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Praja Agency',
                style: TextStyle(
                  color: const Color(0xFF0F172A),
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.notifications_none, color: Color(0xFF0F172A)),
              onPressed: () {
                HapticFeedback.lightImpact();
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          formattedDate,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        Builder(
          builder: (context) {
            final provider = context.watch<AppProvider>();
            final stats = provider.dashboardStats;
            return Row(
              children: [
                _buildQuickStatItem(
                  icon: Icons.check_circle,
                  label: 'Completed',
                  value: '${stats.completedTickets}',
                  color: const Color(0xFF10B981),
                ),
                const SizedBox(width: 20),
                _buildQuickStatItem(
                  icon: Icons.pending_actions,
                  label: 'Pending',
                  value: '${stats.pendingTickets}',
                  color: const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 20),
                _buildQuickStatItem(
                  icon: Icons.cancel,
                  label: 'Cancelled',
                  value: '${stats.cancelledTickets}',
                  color: const Color(0xFFEF4444),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildQuickStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTypography.labelLarge.copyWith(
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: AppTypography.captionSmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCardsRow(AppProvider provider) {
    final stats = _calculateStats(provider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.analytics, size: 16, color: Color(0xFF4F46E5)),
            ),
            const SizedBox(width: 10),
            Text(
              'Financial Overview',
              style: AppTypography.subheadingSmall.copyWith(
                color: const Color(0xFF0F172A),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Total Earning',
                value: CurrencyFormatter.formatCurrencyNoDecimals(stats.totalEarnings),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                title: 'Realized Profit',
                value: CurrencyFormatter.formatCurrencyNoDecimals(stats.totalProfit),
                isProfit: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Total Pending',
                value: CurrencyFormatter.formatCurrencyNoDecimals(stats.totalPending),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                title: 'Total Tickets',
                value: '${stats.totalTickets}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    bool isProfit = false,
  }) {
    // Labels: small, crisp, slate gray (#64748B), font size 12, weight 400
    // Numbers: large, bold, font size 24, weight 700
    // Realized Profit: Emerald Green (#10B981)
    return InkWell(
      onTap: () => HapticFeedback.lightImpact(),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: isProfit ? const Color(0xFF10B981) : const Color(0xFF0F172A),
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsRow(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppTypography.subheadingSmall.copyWith(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                icon: Icons.confirmation_number,
                label: 'View Tickets',
                onTap: () {
                  HapticFeedback.mediumImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AddTicketScreen()),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.person_add,
                label: 'Add Customer',
                onTap: () {
                  HapticFeedback.mediumImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AddCustomerScreen()),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.payment,
                label: 'Receive Payment',
                onTap: () {
                  HapticFeedback.mediumImpact();
                  _showPaymentTicketSelector(context);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    // Sleek, flat SaaS buttons with ElevatedButton styling
    // Background: #F1F5F9, Border: transparent, Text/Icon: #4F46E5
    // BorderRadius: 8, Padding: horizontal 16, vertical 12
    return ElevatedButton(
      onPressed: () {
        HapticFeedback.mediumImpact();
        onTap();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFF1F5F9),
        foregroundColor: const Color(0xFF4F46E5),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Colors.transparent, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF4F46E5), size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF4F46E5),
              fontSize: 13,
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
          _buildFilterChip('All', TicketFilter.all),
          const SizedBox(width: 8),
          _buildFilterChip('Paid', TicketFilter.paid),
          const SizedBox(width: 8),
          _buildFilterChip('Pending', TicketFilter.pending),
          const SizedBox(width: 8),
          _buildFilterChip('Cancelled', TicketFilter.cancelled),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, TicketFilter filter) {
    final isSelected = _selectedFilter == filter;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.primaryGradient : null,
          color: isSelected ? null : AppTheme.darkCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? Colors.transparent 
                : AppTheme.primaryColor.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[400],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  int _getYesterdayBookings(AppProvider provider) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return provider.tickets.where((t) {
      return t.createdAt.year == yesterday.year &&
             t.createdAt.month == yesterday.month &&
             t.createdAt.day == yesterday.day;
    }).length;
  }

  String _getEarningsTrend(AppProvider provider) {
    final now = DateTime.now();
    final thisWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    
    double thisWeekProfit = 0;
    double lastWeekProfit = 0;
    
    for (final ticket in provider.tickets) {
      double ticketProfit = 0;
      
      if (ticket.status == TicketStatus.cancelled) {
        final amountRetained = ticket.paidAmount - ticket.refundAmount;
        ticketProfit = amountRetained > 0 ? amountRetained : 0;
      } else if (ticket.status == TicketStatus.completed || ticket.status == TicketStatus.booked) {
        ticketProfit = ticket.paidAmount > ticket.totalAmount 
            ? (ticket.paidAmount - ticket.totalAmount) 
            : 0;
      }
      
      if (ticket.createdAt.isAfter(thisWeekStart) && ticket.status != TicketStatus.cancelled) {
        thisWeekProfit += ticketProfit;
      } else if (ticket.createdAt.isAfter(lastWeekStart) && 
                 ticket.createdAt.isBefore(thisWeekStart) && 
                 ticket.status != TicketStatus.cancelled) {
        lastWeekProfit += ticketProfit;
      }
    }
    
    if (lastWeekProfit == 0) {
      return thisWeekProfit > 0 ? '₹${thisWeekProfit.toStringAsFixed(0)}' : '₹0';
    }
    
    final change = thisWeekProfit - lastWeekProfit;
    final sign = change >= 0 ? '+' : '';
    return '$sign₹${change.toStringAsFixed(0)}';
  }

  String _getPendingTrend(AppProvider provider) {
    final now = DateTime.now();
    final thisWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    
    double thisWeekPending = 0;
    double lastWeekPending = 0;
    
    for (final ticket in provider.tickets) {
      if (ticket.status == TicketStatus.cancelled) continue;
      
      final pending = (ticket.totalAmount - ticket.paidAmount).clamp(0, double.infinity);
      
      if (ticket.createdAt.isAfter(thisWeekStart)) {
        thisWeekPending += pending;
      } else if (ticket.createdAt.isAfter(lastWeekStart) && 
                 ticket.createdAt.isBefore(thisWeekStart)) {
        lastWeekPending += pending;
      }
    }
    
    final change = thisWeekPending - lastWeekPending;
    final sign = change >= 0 ? '+' : '';
    return '$sign₹${change.toStringAsFixed(0)}';
  }

  void _showAddPaymentDialog(Ticket ticket) {
    final amountController = TextEditingController();
    final remaining = ticket.totalAmount - ticket.paidAmount;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: const Text('Add Payment', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pending: ${CurrencyFormatter.formatCurrency(remaining)}',
              style: TextStyle(color: Colors.grey[400]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Amount',
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: const Icon(Icons.currency_rupee, color: AppTheme.successColor),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text);
              if (amount == null || amount <= 0) return;
              
              final provider = context.read<AppProvider>();
              final ticketPending = ticket.totalAmount - ticket.paidAmount;
              
              if (amount <= ticketPending) {
                final updatedTicket = ticket.copyWith(
                  paidAmount: ticket.paidAmount + amount,
                );
                await provider.updateTicket(updatedTicket);
              } else {
                final excessAmount = amount - ticketPending;
                final updatedTicket = ticket.copyWith(
                  paidAmount: ticket.totalAmount,
                );
                await provider.updateTicket(updatedTicket);
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Full payment received! Excess ${CurrencyFormatter.formatCurrency(excessAmount)} added to customer advance balance'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              }
              
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Added ${CurrencyFormatter.formatCurrency(amount)} payment'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successColor),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showCancelTicketDialog(Ticket ticket) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: const Text('Cancel Ticket', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to cancel this ticket for ${ticket.customerName}?',
          style: TextStyle(color: Colors.grey[400]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('No', style: TextStyle(color: Colors.grey[400])),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TicketCancellationScreen(ticket: ticket),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  IconData _getStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return Icons.confirmation_number;
      case TicketStatus.pendingPayment:
        return Icons.pending;
      case TicketStatus.partialPaid:
        return Icons.pending_actions;
      case TicketStatus.completed:
        return Icons.check_circle;
      case TicketStatus.cancelled:
        return Icons.cancel;
    }
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return AppTheme.successColor;
      case TicketStatus.pendingPayment:
      case TicketStatus.partialPaid:
        return AppTheme.warningColor;
      case TicketStatus.cancelled:
        return AppTheme.errorColor;
      case TicketStatus.completed:
        return AppTheme.primaryColor;
    }
  }

  Widget _buildQuickActionFAB(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.2),
                Colors.white.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: FloatingActionButton(
            heroTag: 'dashboard_fab',
            onPressed: () => _showQuickActionsMenu(context),
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }

  void _showQuickActionsMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Quick Actions',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildQuickActionButton(
              context: context,
              icon: Icons.confirmation_number,
              label: 'Add Ticket',
              color: AppTheme.primaryColor,
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddTicketScreen()),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildQuickActionButton(
              context: context,
              icon: Icons.payment,
              label: 'Add Payment',
              color: const Color(0xFF2ed573),
              onTap: () {
                Navigator.pop(ctx);
                _showPaymentTicketSelector(context);
              },
            ),
            const SizedBox(height: 12),
            _buildQuickActionButton(
              context: context,
              icon: Icons.cancel_outlined,
              label: 'Cancel Ticket',
              color: const Color(0xFFff4757),
              onTap: () {
                Navigator.pop(ctx);
                _showCancelTicketSelector(context);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.1),
                  Colors.white.withOpacity(0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: color.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.3), color.withOpacity(0.15)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: color.withOpacity(0.4),
                      width: 1,
                    ),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 16),
                Text(
                  label,
                  style: AppTypography.bodyLarge.copyWith(
                    color: Colors.white.withOpacity(0.95),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.4)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPaymentTicketSelector(BuildContext context) {
    final provider = context.read<AppProvider>();
    final pendingTickets = provider.tickets.where((t) => 
      t.hasPendingPayment && t.status != TicketStatus.cancelled
    ).toList();

    if (pendingTickets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pending tickets for payment'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Select Ticket for Payment',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: pendingTickets.length,
                itemBuilder: (ctx, index) {
                  final ticket = pendingTickets[index];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.warningColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.confirmation_number, color: AppTheme.warningColor),
                    ),
                    title: Text(
                      ticket.customerName,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      'Pending: ${CurrencyFormatter.formatCurrency(ticket.pendingAmount)}',
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showAddPaymentDialog(ticket);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCancelTicketSelector(BuildContext context) {
    final provider = context.read<AppProvider>();
    final activeTickets = provider.tickets.where((t) => 
      t.status != TicketStatus.cancelled
    ).toList();

    if (activeTickets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active tickets to cancel'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Select Ticket to Cancel',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: activeTickets.length,
                itemBuilder: (ctx, index) {
                  final ticket = activeTickets[index];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.cancel_outlined, color: AppTheme.errorColor),
                    ),
                    title: Text(
                      ticket.customerName,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      '${ticket.fromStation} → ${ticket.toStation}',
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showCancelTicketDialog(ticket);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTicketDetails(String ticketId) {
    // This method can be implemented if needed
  }
}
