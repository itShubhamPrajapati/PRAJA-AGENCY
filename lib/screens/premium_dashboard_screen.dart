  import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/ticket_service.dart';
import '../services/navigation_service.dart';
import '../services/database_service.dart';
import '../services/export_service.dart';
import '../widgets/dashboard/premium_dashboard_components.dart';
import '../widgets/widgets.dart' hide EmptyState;
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';
import '../utils/formatters.dart';
import '../utils/app_animations.dart';
import '../widgets/fab_menu.dart';
import 'premium_add_ticket_screen.dart';
import 'add_customer_screen.dart';
import 'ticket_cancellation_screen.dart';

class PremiumDashboardScreen extends StatefulWidget {
  const PremiumDashboardScreen({super.key});

  @override
  State<PremiumDashboardScreen> createState() => _PremiumDashboardScreenState();
}

class _PremiumDashboardScreenState extends State<PremiumDashboardScreen> with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  List<Ticket> _searchResults = [];
  DateTime? _selectedFilterDate;
  TicketFilter _selectedFilter = TicketFilter.all;
  
  // Animation controller for fade and slide animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // Initialize animation: 500ms duration with easeOutCubic curve
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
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

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: _buildAppBar(),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const ShimmerStatsGrid();
          }

          if (_isSearching && _searchController.text.isNotEmpty) {
            return _buildSearchResults();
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
                      _buildHeaderSection(provider),
                      const SizedBox(height: 24),
                      _buildFinancialSummary(provider),
                      const SizedBox(height: 24),
                      _buildQuickActions(provider),
                      const SizedBox(height: 24),
                      _buildTodayTickets(provider),
                      const SizedBox(height: 24),
                      _buildRecentActivity(provider),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return DashboardHeader(
      appName: 'Praja Agency',
      greeting: '$_greeting 👋',
      isSearching: _isSearching,
      searchController: _searchController,
      onSearchTap: () {
        setState(() {
          _isSearching = !_isSearching;
          if (!_isSearching) {
            _searchController.clear();
            _searchResults = [];
          }
        });
      },
      onSearchChanged: (value) {
        final provider = context.read<AppProvider>();
        _performSearch(value, provider);
        setState(() {});
      },
      onSearchClose: () {
        _searchController.clear();
        setState(() => _searchResults = []);
      },
    );
  }

  Widget _buildSearchResults() {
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
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TicketItemTile(
            ticket: ticket,
            onTap: () => _showTicketDetails(ticket.id),
          ),
        );
      },
    );
  }

  Widget _buildHeaderSection(AppProvider provider) {
    final now = DateTime.now();
    final dateFormat = DateFormat('EEEE, MMMM d');
    final stats = provider.dashboardStats;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Dashboard',
                style: AppTypography.headingMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 14,
                color: AppTheme.primaryColor.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Text(
                dateFormat.format(now),
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.grey[400],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildQuickStatItem(
                icon: Icons.check_circle,
                label: 'Completed',
                value: '${stats.completedTickets}',
                color: AppTheme.successColor,
              ),
              const SizedBox(width: 16),
              _buildQuickStatItem(
                icon: Icons.pending_actions,
                label: 'Pending',
                value: '${stats.pendingTickets}',
                color: AppTheme.warningColor,
              ),
              const SizedBox(width: 16),
              _buildQuickStatItem(
                icon: Icons.cancel,
                label: 'Cancelled',
                value: '${stats.cancelledTickets}',
                color: AppTheme.errorColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[400],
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

  Widget _buildFinancialSummary(AppProvider provider) {
    double totalEarning = 0;
    double realizedProfit = 0;
    double totalPending = 0;

    for (var ticket in provider.tickets) {
      if (ticket.status == TicketStatus.cancelled) {
        double netRevenue = ticket.amountPaid - (ticket.cancellationData?.refundToCustomer ?? 0.0);
        double netCost = ticket.costPrice - (ticket.cancellationData?.refundFromIRCTC ?? 0.0);
        realizedProfit += (netRevenue - netCost);
        continue;
      }

      totalEarning += ticket.amountPaid;

      if (ticket.amountPaid >= ticket.sellingPrice) {
        double actualProfit = ticket.amountPaid - ticket.costPrice;
        if (actualProfit > 0) {
          realizedProfit += actualProfit;
        }
      }
    }

    for (var customer in provider.customers) {
      totalPending += customer.totalPending;
    }

    final stats = DashboardStats(
      totalEarnings: totalEarning,
      totalPending: totalPending,
      totalProfit: realizedProfit,
      totalTickets: provider.tickets.where((t) => t.status != TicketStatus.cancelled).length,
      completedTickets: provider.tickets.where((t) => t.isFullyPaid && t.status != TicketStatus.cancelled).length,
      pendingTickets: provider.tickets.where((t) => !t.isFullyPaid && t.status != TicketStatus.cancelled).length,
      cancelledTickets: provider.tickets.where((t) => t.status == TicketStatus.cancelled).length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.analytics, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Text(
              'Financial Summary',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FinancialSummaryGrid(
          stats: stats,
          walletBalance: CurrencyFormatter.formatCurrencyNoDecimals(totalEarning),
          todayProfit: CurrencyFormatter.formatCurrencyNoDecimals(realizedProfit),
          onWalletTap: () {},
          onProfitTap: () {},
          onExpensesTap: () {},
          onTicketsTap: () {},
          profitTrend: null,
          pendingTrend: null,
        ),
      ],
    );
  }

  Widget _buildAnalyticsSection(AppProvider provider) {
    final weeklyData = _getWeeklyData(provider);
    final currentWeekTotal = weeklyData.isNotEmpty ? weeklyData.reduce((a, b) => a + b) : 0.0;
    final previousWeekTotal = _getPreviousWeekTotal(provider);
    final percentChange = previousWeekTotal > 0 
        ? ((currentWeekTotal - previousWeekTotal) / previousWeekTotal * 100)
        : (currentWeekTotal > 0 ? 100 : 0);
    
    String insight;
    if (percentChange > 0) {
      insight = 'Your profit increased by ${percentChange.abs().toStringAsFixed(0)}% this week';
    } else if (percentChange < 0) {
      insight = 'Your profit decreased by ${percentChange.abs().toStringAsFixed(0)}% this week';
    } else {
      insight = 'No profit change this week';
    }

    return AnalyticsCard(
      weeklyData: weeklyData,
      monthlyData: weeklyData,
      currentWeekTotal: currentWeekTotal,
      previousWeekTotal: previousWeekTotal,
      insight: insight,
    );
  }

  double _getPreviousWeekTotal(AppProvider provider) {
    final now = DateTime.now();
    double total = 0;
    
    for (var i = 13; i >= 7; i--) {
      final date = now.subtract(Duration(days: i));
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      
      final dayEarnings = provider.tickets
          .where((t) =>
              t.createdAt.isAfter(dayStart) &&
              t.createdAt.isBefore(dayEnd) &&
              t.status != TicketStatus.cancelled)
          .fold(0.0, (sum, t) => sum + t.paidAmount);
      
      total += dayEarnings;
    }
    
    return total;
  }

  List<double> _getWeeklyData(AppProvider provider) {
    final now = DateTime.now();
    final data = <double>[];

    for (var i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final dayEarnings = provider.tickets
          .where((t) =>
              t.createdAt.isAfter(dayStart) &&
              t.createdAt.isBefore(dayEnd) &&
              t.status != TicketStatus.cancelled)
          .fold(0.0, (sum, t) => sum + t.paidAmount);

      data.add(dayEarnings);
    }

    return data;
  }

  /// Calculate profit for current vs previous week (real values, not percentages)
  String _calculateProfitTrend(AppProvider provider) {
    final now = DateTime.now();
    final thisWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    
    double thisWeekProfit = 0;
    double lastWeekProfit = 0;
    
    for (final ticket in provider.tickets) {
      double ticketProfit = 0;
      
      if (ticket.status == TicketStatus.cancelled) {
        // Cancelled: profit = amount retained (paid - refund)
        final amountRetained = ticket.paidAmount - ticket.refundAmount;
        ticketProfit = amountRetained > 0 ? amountRetained : 0;
      } else if (ticket.status == TicketStatus.completed || ticket.status == TicketStatus.booked) {
        // Active: profit = only if overpaid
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
    
    // Return absolute profit values, not percentages
    if (lastWeekProfit == 0) {
      return thisWeekProfit > 0 ? '₹${thisWeekProfit.toStringAsFixed(0)}' : '₹0';
    }
    
    final change = thisWeekProfit - lastWeekProfit;
    final sign = change >= 0 ? '+' : '';
    return '$sign₹${change.toStringAsFixed(0)}';
  }

  /// Calculate pending for current vs previous week (real values, not percentages)
  String _calculatePendingTrend(AppProvider provider) {
    final now = DateTime.now();
    final thisWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    
    double thisWeekPending = 0;
    double lastWeekPending = 0;
    
    for (final ticket in provider.tickets) {
      double pending = 0;
      
      if (ticket.status != TicketStatus.cancelled) {
        // For active tickets, pending = total - paid (minimum 0)
        pending = (ticket.totalAmount - ticket.paidAmount).clamp(0, double.infinity);
      }
      // For cancelled tickets, pending = 0
      
      if (ticket.createdAt.isAfter(thisWeekStart) && ticket.status != TicketStatus.cancelled) {
        thisWeekPending += pending;
      } else if (ticket.createdAt.isAfter(lastWeekStart) && 
                 ticket.createdAt.isBefore(thisWeekStart) &&
                 ticket.status != TicketStatus.cancelled) {
        lastWeekPending += pending;
      }
    }
    
    // Return absolute pending values, not percentages
    final change = thisWeekPending - lastWeekPending;
    final sign = change >= 0 ? '+' : '';
    return '$sign₹${change.toStringAsFixed(0)}';
  }

  Widget _buildQuickActions(AppProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.flash_on, size: 16, color: AppTheme.primaryColor),
            ),
            const SizedBox(width: 10),
            Text(
              'Quick Actions',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildActionButton(
              icon: Icons.visibility,
              label: 'View Tickets',
              color: AppTheme.primaryColor,
              onTap: () => _showAllTickets(provider),
            ),
            const SizedBox(width: 12),
            _buildActionButton(
              icon: Icons.person_add,
              label: 'Add Customer',
              color: AppTheme.successColor,
              onTap: () => _openAddCustomer(context),
            ),
          ],
        ),
      ],
    );
  }

  void _showAllTickets(AppProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (ctx, scrollController) => _buildAllTicketsSheet(
          ctx, provider, scrollController,
        ),
      ),
    );
  }

  Widget _buildAllTicketsSheet(
    BuildContext context,
    AppProvider provider,
    ScrollController scrollController,
  ) {
    final tickets = provider.tickets;
    
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'All Tickets (${tickets.length})',
                style: AppTypography.subheadingSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        const Divider(color: Colors.grey),
        Expanded(
          child: tickets.isEmpty
              ? const Center(
                  child: Text(
                    'No tickets yet',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: tickets.length,
                  itemBuilder: (ctx, index) {
                    final ticket = tickets[index];
                    return _buildTicketListItem(ticket);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTicketListItem(Ticket ticket) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.2),
        ),
      ),
      child: ListTile(
        onTap: () => _showTicketDetails(ticket.id),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getStatusColor(ticket.status).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.confirmation_number,
            color: _getStatusColor(ticket.status),
            size: 20,
          ),
        ),
        title: Text(
          ticket.customerName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${ticket.fromStation} → ${ticket.toStation} • ${ticket.travelDate.day}/${ticket.travelDate.month}/${ticket.travelDate.year}',
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 12,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₹${ticket.totalAmount.toStringAsFixed(0)}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _getStatusColor(ticket.status).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                ticket.status.name.toUpperCase(),
                style: TextStyle(
                  color: _getStatusColor(ticket.status),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return AppTheme.primaryColor;
      case TicketStatus.completed:
        return AppTheme.successColor;
      case TicketStatus.cancelled:
        return AppTheme.errorColor;
      default:
        return Colors.grey;
    }
  }

  void _openAddCustomer(BuildContext context) {
    NavigationService.navigateTo(context, const AddCustomerScreen());
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticUtil.light();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayTickets(AppProvider provider) {
    final todayTickets = provider.tickets.where((t) {
      final now = DateTime.now();
      final travelDate = DateTime(t.travelDate.year, t.travelDate.month, t.travelDate.day);
      final today = DateTime(now.year, now.month, now.day);
      return DateUtils.isSameDay(travelDate, today);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.today, size: 16, color: AppTheme.successColor),
                ),
                const SizedBox(width: 10),
                Text(
                  "Today's Tickets",
                  style: AppTypography.subheadingSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${todayTickets.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TicketFilterChips(
          selected: _selectedFilter,
          onChanged: (filter) => setState(() => _selectedFilter = filter),
        ),
        const SizedBox(height: 16),
        if (todayTickets.isEmpty)
          const EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: 'No tickets for today',
            subtitle: 'Add a new ticket to get started',
          )
        else
          ...todayTickets.map((ticket) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TicketItemTile(
                  ticket: ticket,
                  onTap: () => _showTicketDetails(ticket.id),
                  onPaymentTap: () => _showAddPaymentDialog(ticket),
                  onCancelTap: () => _showCancelTicketDialog(ticket),
                ),
              )),
      ],
    );
  }

  Widget _buildRecentActivity(AppProvider provider) {
    var allTickets = List<Ticket>.from(provider.tickets)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (_selectedFilter != TicketFilter.all) {
      allTickets = TicketService.filterByStatus(allTickets, _selectedFilter);
    }

    final filteredTickets = _selectedFilterDate != null
        ? allTickets.where((ticket) {
            return DateUtils.isSameDay(ticket.travelDate, _selectedFilterDate);
          }).toList()
        : allTickets.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.recent_actors, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Text(
              'Recent Activity',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (filteredTickets.isEmpty)
          const EmptyState(
            icon: Icons.history,
            title: 'No recent activity',
            subtitle: 'Booked tickets will appear here',
          )
        else
          ...filteredTickets.map((ticket) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildActivityItem(ticket),
              )),
      ],
    );
  }

  Widget _buildActivityItem(Ticket ticket) {
    final timeAgo = _getTimeAgo(ticket.createdAt);

    return ActivityTile(
      title: 'Ticket ${ticket.status.name}',
      subtitle: '${ticket.fromStation} → ${ticket.toStation}',
      time: timeAgo,
      amount: ticket.totalAmount,
      icon: Icons.confirmation_number,
      color: AppTheme.primaryColor,
      onTap: () => _showTicketDetails(ticket.id),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return DateFormat('dd MMM').format(dateTime);
  }

  Widget _buildFAB(BuildContext context) {
    return const FabMenu();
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
      return false;
    }).toList();

    setState(() => _searchResults = results);
  }

  void _showTicketDetails(String ticketId) {
    if (!mounted) return;

    final provider = context.read<AppProvider>();
    final ticket = provider.tickets.where((t) => t.id == ticketId).firstOrNull;
    if (ticket == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (ctx, scrollController) => _buildTicketDetailSheet(
          ctx, ticket, scrollController,
        ),
      ),
    );
  }

  Widget _buildTicketDetailSheet(
    BuildContext context,
    Ticket ticket,
    ScrollController scrollController,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    final provider = context.read<AppProvider>();

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              // ===== HEADER & STATUS =====
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.customerName,
                          style: AppTypography.headingSmall.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'PNR: ${ticket.pnrNumber}',
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Dynamic Status Badge
                  _buildPaymentStatusBadge(ticket),
                ],
              ),
              const SizedBox(height: 20),

              // ===== ACTION ROW =====
              _buildActionRow(ticket),
              const SizedBox(height: 24),

              // ===== FINANCIAL BREAKDOWN CARD =====
              _buildFinancialBreakdownCard(ticket),
              const SizedBox(height: 24),

              // ===== PASSENGERS SECTION =====
              if (ticket.passengers.isNotEmpty) ...[
                Text(
                  'Passengers',
                  style: AppTypography.subheadingSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...ticket.passengers.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.darkCard,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                          child: Text(
                            p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                            style: const TextStyle(color: AppTheme.primaryColor),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: AppTypography.bodyMedium.copyWith(color: Colors.white),
                              ),
                              Text(
                                '${p.age} yrs • ${p.gender.displayName}',
                                style: AppTypography.bodySmall.copyWith(color: Colors.grey[400]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )),
                const SizedBox(height: 16),
              ],

              // ===== FLIGHT/TRAIN DETAILS =====
              _buildDetailCard([
                _DetailItem('From', ticket.fromStation),
                _DetailItem('To', ticket.toStation),
                _DetailItem('Date', dateFormat.format(ticket.travelDate)),
                _DetailItem('Time', ticket.travelTime),
                _DetailItem('Type', ticket.ticketType.displayName),
              ]),
              const SizedBox(height: 24),

              // ===== PAYMENT TIMELINE =====
              _buildPaymentTimeline(ticket, provider),
            ],
          ),
        ),
      ],
    );
  }

  // ===== HELPER WIDGETS =====

  Widget _buildPaymentStatusBadge(Ticket ticket) {
    final pendingAmount = ticket.pendingAmount;
    final isPaidInFull = pendingAmount == 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isPaidInFull 
            ? AppTheme.successColor.withValues(alpha: 0.15)
            : AppTheme.warningColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPaidInFull 
              ? AppTheme.successColor.withValues(alpha: 0.3)
              : AppTheme.warningColor.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        isPaidInFull 
            ? 'PAID IN FULL'
            : '₹${pendingAmount.toStringAsFixed(0)} PENDING',
        style: AppTypography.bodySmall.copyWith(
          color: isPaidInFull ? AppTheme.successColor : AppTheme.warningColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

Widget _buildActionRow(Ticket ticket) {
    return Row(
      children: [
        Expanded(
          child: _ActionChip(
            icon: Icons.share,
            label: 'Share Invoice',
            onTap: () => _shareInvoice(ticket),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionChip(
            icon: Icons.download,
            label: 'Download PDF',
            onTap: () => _downloadPdf(ticket),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionChip(
            icon: Icons.edit,
            label: 'Edit',
            onTap: () {},
          ),
        ),
      ],
    );
  }

  Future<void> _shareInvoice(Ticket ticket) async {
    try {
      final exportService = ExportService();
      
      final pdfPath = await exportService.generateTicketReceipt(ticket);
      
      final customer = context.read<AppProvider>().getCustomerById(ticket.customerId);
      final phoneNumber = customer?.phoneNumber;
      
      final pending = ticket.totalAmount - ticket.paidAmount;
      final status = pending > 0 ? 'Pending: ₹${pending.toStringAsFixed(0)}' : 'Paid in Full';
      
      final message = '''🧾 *${ticket.customerName}*
━━━━━━━━━━━━━━━━
📍 *PNR:* ${ticket.pnrNumber}
📅 ${ticket.travelDate.day}/${ticket.travelDate.month}/${ticket.travelDate.year}
🚉 ${ticket.fromStation} → ${ticket.toStation}
👥 ${ticket.passengers.map((p) => p.name).join(', ')}
━━━━━━━━━━━━━━━━
💰 *Total:* ₹${ticket.totalAmount.toStringAsFixed(0)}
✅ *Paid:* ₹${ticket.paidAmount.toStringAsFixed(0)}
📌 *Status:* $status
━━━━━━━━━━━━━━━━
_Generated by Praja Agency_
''';
      
      if (phoneNumber != null && phoneNumber.isNotEmpty) {
        final waUri = Uri.parse('https://wa.me/${_formatPhoneNumber(phoneNumber)}?text=${Uri.encodeComponent(message)}');
        if (await canLaunchUrl(waUri)) {
          await launchUrl(waUri, mode: LaunchMode.externalApplication);
        }
      }
      
      await exportService.shareFile(pdfPath);
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing invoice: $e')),
        );
      }
    }
  }

  String _formatPhoneNumber(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.startsWith('91') && digits.length > 10) {
      return '+' + digits;
    } else if (digits.length == 10) {
      return '+91' + digits;
    }
    return '+91$digits';
  }

  Future<void> _downloadPdf(Ticket ticket) async {
    try {
      final exportService = ExportService();
      final pdfPath = await exportService.generateTicketReceipt(ticket);
      await exportService.shareFile(pdfPath);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF generated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating PDF: $e')),
        );
      }
    }
  }

  Widget _buildFinancialBreakdownCard(Ticket ticket) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // TOP HALF - Customer Billing
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Customer Billing',
                  style: AppTypography.subheadingSmall.copyWith(
                    color: Colors.grey[400],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _FinancialItem(
                        label: 'Selling Price',
                        value: ticket.sellingPrice,
                        valueColor: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: _FinancialItem(
                        label: 'Amount Paid',
                        value: ticket.amountPaid,
                        valueColor: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: _FinancialItem(
                        label: 'Balance Due',
                        value: ticket.pendingAmount,
                        valueColor: ticket.pendingAmount > 0 
                            ? AppTheme.warningColor 
                            : AppTheme.successColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // DIVIDER
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          // BOTTOM HALF - Agent Analytics
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Agent Analytics',
                  style: AppTypography.subheadingSmall.copyWith(
                    color: Colors.grey[400],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _FinancialItem(
                        label: 'IRCTC Cost',
                        value: ticket.costPrice,
                        valueColor: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: _FinancialItem(
                        label: 'Net Profit',
                        value: ticket.profit,
                        valueColor: ticket.profit > 0 
                            ? AppTheme.successColor 
                            : Colors.grey[500]!,
                        highlight: ticket.profit > 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(List<_DetailItem> items) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: items.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.label,
                style: AppTypography.bodyMedium.copyWith(color: Colors.grey[400]),
              ),
              Text(
                item.value,
                style: AppTypography.bodyMedium.copyWith(color: Colors.white),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildPaymentTimeline(Ticket ticket, AppProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.timeline, color: Colors.grey, size: 20),
            const SizedBox(width: 8),
            Text(
              'Payment Timeline',
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<LedgerEntry>>(
          future: DatabaseService().getLedgerEntriesByTicketId(ticket.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final entries = snapshot.data ?? [];
            if (entries.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'No payment history yet',
                    style: AppTypography.bodyMedium.copyWith(color: Colors.grey[500]),
                  ),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                final isCredit = entry.type == LedgerType.credit;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.darkCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCredit 
                          ? AppTheme.successColor.withValues(alpha: 0.2)
                          : Colors.red.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isCredit ? AppTheme.successColor : Colors.red)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                          color: isCredit ? AppTheme.successColor : Colors.red,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCredit ? 'Payment Received' : 'Ticket Booked',
                              style: AppTypography.bodyMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              DateFormat('dd MMM yyyy, hh:mm a').format(entry.date),
                              style: AppTypography.bodySmall.copyWith(
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${isCredit ? '+' : '-'}₹${entry.amount.toStringAsFixed(0)}',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isCredit ? AppTheme.successColor : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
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
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixIcon: Icon(Icons.currency_rupee, color: AppTheme.successColor),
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
            onPressed: () {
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
}

// ===== HELPER CLASSES =====

class _DetailItem {
  final String label;
  final String value;
  _DetailItem(this.label, this.value);
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.grey[400]),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey[300],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinancialItem extends StatelessWidget {
  final String label;
  final double value;
  final Color valueColor;
  final bool highlight;

  const _FinancialItem({
    required this.label,
    required this.value,
    required this.valueColor,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.grey[500],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '₹${value.toStringAsFixed(0)}',
          style: AppTypography.bodyLarge.copyWith(
            color: valueColor,
            fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
            fontSize: highlight ? 18 : 16,
          ),
        ),
      ],
    );
  }
}