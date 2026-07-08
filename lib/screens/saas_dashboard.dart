import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/navigation_service.dart';
import '../utils/saas_theme.dart';
import '../widgets/saas_components.dart';
import '../widgets/saas_inputs.dart';
import '../models/models.dart';
import 'screens.dart';

/// Redesigned Dashboard Screen - SaaS Style
/// Modern business dashboard like Razorpay/Paytm
class SaaSDashboard extends StatefulWidget {
  const SaaSDashboard({super.key});

  @override
  State<SaaSDashboard> createState() => _SaaSDashboardState();
}

class _SaaSDashboardState extends State<SaaSDashboard> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().refreshDashboardStats();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaaSTheme.background,
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return CustomScrollView(
            slivers: [
              // App Bar
              SliverToBoxAdapter(
                child: _buildHeader(context, provider),
              ),

              // Search Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SaaSTheme.spaceMd,
                  ),
                  child: SaaSSearchBar(
                    controller: _searchController,
                    hint: 'Search tickets, customers...',
                    onChanged: (value) {
                      provider.searchTickets(value);
                    },
                    onClear: () {
                      provider.loadTickets();
                    },
                  ),
                ),
              ),

              // Summary Cards
              SliverToBoxAdapter(
                child: _buildSummaryCards(provider),
              ),

              // Analytics Section
              SliverToBoxAdapter(
                child: _buildAnalyticsSection(provider),
              ),

              // Recent Activity Section
              SliverToBoxAdapter(
                child: _buildRecentActivity(provider),
              ),

              // Bottom padding
              const SliverToBoxAdapter(
                child: SizedBox(height: 100),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

  Widget _buildHeader(BuildContext context, AppProvider provider) {
    final now = DateTime.now();
    final greeting = _getGreeting(now.hour);

    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: const BoxDecoration(
        color: SaaSTheme.surface,
        border: Border(
          bottom: BorderSide(color: SaaSTheme.border),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1 - value)),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      '$greeting 👋',
                      style: SaaSTheme.headingMedium,
                    ),
                  ),
                  const SizedBox(height: SaaSTheme.spaceXs),
                  Text(
                    "Here's your business overview",
                    style: SaaSTheme.bodySmall.copyWith(
                      color: SaaSTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                // Notification Icon
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined),
                      color: SaaSTheme.textSecondary,
                      onPressed: () {
                        // TODO: Navigate to notifications
                      },
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: SaaSTheme.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
                // Profile Avatar
                const InitialsAvatar(
                  name: 'Agent',
                  size: 40,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getGreeting(int hour) {
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  double _getWalletBalance(AppProvider provider) {
    double total = 0;
    for (final booking in provider.bookingIds) {
      total += booking.balance;
    }
    return total;
  }

  Widget _buildSummaryCards(AppProvider provider) {
    final stats = provider.dashboardStats;

    return Padding(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Overview'),
          const SizedBox(height: SaaSTheme.spaceSm),
          LayoutBuilder(
            builder: (context, constraints) {
              // Responsive: 2 columns on mobile, 4 on tablet
              final crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
              final spacing = SaaSTheme.spaceSm;
              final itemWidth = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  _buildStatCard(
                    width: itemWidth,
                    label: 'Wallet Balance',
                    value: '₹${_getWalletBalance(provider).toStringAsFixed(0)}',
                    icon: Icons.account_balance_wallet,
                    iconColor: SaaSTheme.primary,
                    gradient: SaaSTheme.primaryGradient,
                  ),
                  _buildStatCard(
                    width: itemWidth,
                    label: 'Total Profit',
                    value: '₹${stats.totalProfit.toStringAsFixed(0)}',
                    icon: Icons.trending_up,
                    iconColor: SaaSTheme.success,
                  ),
                  _buildStatCard(
                    width: itemWidth,
                    label: 'Expenses',
                    value: '₹${provider.totalExpense.toStringAsFixed(0)}',
                    icon: Icons.receipt_long,
                    iconColor: SaaSTheme.error,
                  ),
                  _buildStatCard(
                    width: itemWidth,
                    label: 'Active Tickets',
                    value: '${stats.totalTickets}',
                    icon: Icons.confirmation_number,
                    iconColor: SaaSTheme.warning,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required double width,
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    Gradient? gradient,
  }) {
    return SizedBox(
      width: width,
      child: gradient != null
          ? Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
                boxShadow: [
                  BoxShadow(
                    color: (gradient.colors.first).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _buildStatContent(label, value, icon, Colors.white),
            )
          : SaaSCard(
              child: _buildStatContent(label, value, icon, iconColor),
            ),
    );
  }

  Widget _buildStatContent(String label, String value, IconData icon, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceSm),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
          ],
        ),
        const SizedBox(height: SaaSTheme.spaceMd),
        Text(
          value,
          style: SaaSTheme.numberLarge.copyWith(color: color),
        ),
        const SizedBox(height: SaaSTheme.spaceXs),
        Text(label, style: SaaSTheme.caption),
      ],
    );
  }

  Widget _buildAnalyticsSection(AppProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SaaSTheme.spaceMd),
      child: SaaSCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionHeader(title: 'Analytics', icon: Icons.analytics),
                _buildAnalyticsToggle(),
              ],
            ),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildChartPlaceholder(provider),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SaaSTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleButton('Weekly', true),
          _buildToggleButton('Monthly', false),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          // Toggle state handled by parent
        });
      },
      child: AnimatedContainer(
        duration: SaaSTheme.animationFast,
        padding: const EdgeInsets.symmetric(
          horizontal: SaaSTheme.spaceMd,
          vertical: SaaSTheme.spaceSm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? SaaSTheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
        ),
        child: Text(
          label,
          style: SaaSTheme.bodySmall.copyWith(
            color: isSelected ? SaaSTheme.primary : SaaSTheme.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildChartPlaceholder(AppProvider provider) {
    // Placeholder for chart - in production use fl_chart or syncfusion
    final weeklyEarnings = provider.weeklyEarnings;
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      ),
      child: Column(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final height = (index + 1) * 20.0 + (index % 3) * 10;
                return AnimatedContainer(
                  duration: Duration(milliseconds: 300 + index * 50),
                  width: 30,
                  height: height,
                  decoration: BoxDecoration(
                    gradient: SaaSTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          Text(
            'Weekly Earnings: ₹${weeklyEarnings.toStringAsFixed(0)}',
            style: SaaSTheme.bodySmall.copyWith(color: SaaSTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity(AppProvider provider) {
    final recentTickets = provider.tickets.take(5).toList();

    return Padding(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Recent Transactions',
            icon: Icons.recent_actors,
            actionLabel: 'See All',
            onActionTap: () {
              NavigationService.navigateTo(context, const PremiumTicketsScreen());
            },
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          if (recentTickets.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long,
              title: 'No transactions yet',
              subtitle: 'Add your first ticket to get started',
            )
          else
            SaaSCard(
              padding: const EdgeInsets.symmetric(
                horizontal: SaaSTheme.spaceSm,
                vertical: SaaSTheme.spaceXs,
              ),
              child: Column(
                children: recentTickets.map((ticket) {
                  return TransactionTile(
                    title: ticket.customerName,
                    subtitle: '${ticket.fromStation} → ${ticket.toStation}',
                    amount: ticket.paid,
                    icon: _getStatusIcon(ticket.status),
                    iconColor: _getStatusColor(ticket.status),
                    isCredit: ticket.status != TicketStatus.cancelled,
                    onTap: () => _showTicketDetails(ticket.id),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  IconData _getStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return Icons.check_circle;
      case TicketStatus.pendingPayment:
      case TicketStatus.partialPaid:
        return Icons.pending;
      case TicketStatus.completed:
        return Icons.done_all;
      case TicketStatus.cancelled:
        return Icons.cancel;
    }
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return SaaSTheme.success;
      case TicketStatus.pendingPayment:
      case TicketStatus.partialPaid:
        return SaaSTheme.warning;
      case TicketStatus.completed:
        return SaaSTheme.primary;
      case TicketStatus.cancelled:
        return SaaSTheme.error;
    }
  }

  Widget _buildFAB(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'saas_dashboard_fab',
      onPressed: () => _showQuickActions(context),
      backgroundColor: SaaSTheme.primary,
      child: const Icon(Icons.add, color: Colors.white),
    );
  }

  void _showQuickActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SaaSBottomSheet(
        title: 'Quick Actions',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildQuickActionTile(
              icon: Icons.confirmation_number,
              label: 'Add Ticket',
              color: SaaSTheme.primary,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddTicketScreen()),
                );
              },
            ),
            _buildQuickActionTile(
              icon: Icons.person_add,
              label: 'Add Customer',
              color: SaaSTheme.success,
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to add customer
              },
            ),
            _buildQuickActionTile(
              icon: Icons.account_balance_wallet,
              label: 'Add Wallet Entry',
              color: SaaSTheme.warning,
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to wallet entry
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceSm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(label, style: SaaSTheme.bodyMedium),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _showTicketDetails(String ticketId) {
    // Navigate to ticket details
    final ticket = context.read<AppProvider>().getTicketById(ticketId);
    if (ticket != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TicketDetailScreen(ticket: ticket),
        ),
      );
    }
  }
}

/// Placeholder for ticket detail screen navigation
class TicketDetailScreen extends StatelessWidget {
  final Ticket ticket;

  const TicketDetailScreen({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ticket: ${ticket.pnrNumber}'),
      ),
      body: Center(
        child: Text('Ticket Details for ${ticket.customerName}'),
      ),
    );
  }
}