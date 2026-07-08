import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/saas_theme.dart';
import '../widgets/saas_components.dart';
import '../widgets/saas_inputs.dart';
import '../models/models.dart';

/// Redesigned Customer Screen - SaaS Style
class SaaSCustomersScreen extends StatefulWidget {
  const SaaSCustomersScreen({super.key});

  @override
  State<SaaSCustomersScreen> createState() => _SaaSCustomersScreenState();
}

class _SaaSCustomersScreenState extends State<SaaSCustomersScreen> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'All';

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
              // Header
              SliverToBoxAdapter(child: _buildHeader()),

              // Search Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(SaaSTheme.spaceMd),
                  child: Column(
                    children: [
                      SaaSSearchBar(
                        controller: _searchController,
                        hint: 'Search customers...',
                        onChanged: (value) {
                          provider.searchCustomers(value);
                        },
                        onClear: () {
                          provider.loadCustomers();
                        },
                      ),
                      const SizedBox(height: SaaSTheme.spaceSm),
                      _buildFilterChips(),
                    ],
                  ),
                ),
              ),

              // Customer List
              if (provider.customers.isEmpty)
                const SliverFillRemaining(
                  child: EmptyState(
                    icon: Icons.people_outline,
                    title: 'No customers yet',
                    subtitle: 'Add your first customer to get started',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: SaaSTheme.spaceMd),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final customer = provider.customers[index];
                        return _buildCustomerCard(context, customer);
                      },
                      childCount: provider.customers.length,
                    ),
                  ),
                ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'saas_customers_fab',
        onPressed: () => _showAddCustomer(context),
        backgroundColor: SaaSTheme.primary,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: const BoxDecoration(
        color: SaaSTheme.surface,
        border: Border(bottom: BorderSide(color: SaaSTheme.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Customers', style: SaaSTheme.headingMedium),
                  const SizedBox(height: SaaSTheme.spaceXs),
                  Text(
                    'Manage your customer relationships',
                    style: SaaSTheme.bodySmall.copyWith(color: SaaSTheme.textSecondary),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = ['All', 'VIP', 'Regular', 'New'];
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = filter == _selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: SaaSTheme.spaceSm),
            child: SaaSChip(
              label: filter,
              isSelected: isSelected,
              selectedColor: SaaSTheme.primary,
              onTap: () {
                setState(() => _selectedFilter = filter);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCustomerCard(BuildContext context, Customer customer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SaaSTheme.spaceSm),
      child: SaaSCard(
        onTap: () => _showCustomerDetails(context, customer),
        child: Row(
          children: [
            InitialsAvatar(name: customer.name, size: 48),
            const SizedBox(width: SaaSTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          customer.name,
                          style: SaaSTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _buildCustomerBadge(customer),
                    ],
                  ),
                  const SizedBox(height: SaaSTheme.spaceXs),
                  Text(
                    customer.phoneNumber,
                    style: SaaSTheme.bodySmall.copyWith(color: SaaSTheme.textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${customer.totalPaid.toStringAsFixed(0)}',
                  style: SaaSTheme.numberMedium.copyWith(color: SaaSTheme.primary),
                ),
                Text(
                  'Total Business',
                  style: SaaSTheme.caption,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerBadge(Customer customer) {
    // Determine badge based on customer properties
    String label;
    Color color;
    
    if (customer.totalProfit > 5000) {
      label = 'VIP';
      color = const Color(0xFFFFD700);
    } else if (customer.totalPending > 1000) {
      label = 'Pending';
      color = SaaSTheme.warning;
    } else {
      label = 'Regular';
      color = SaaSTheme.success;
    }
    
    return StatusBadge(label: label, color: color);
  }

  void _showCustomerDetails(BuildContext context, Customer customer) {
    final provider = context.read<AppProvider>();
    final customerTickets = provider.getTicketsByCustomerId(customer.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: SaaSTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(SaaSTheme.radiusLg)),
          ),
          child: Column(
            children: [
              // Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: SaaSTheme.spaceSm),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SaaSTheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(SaaSTheme.spaceMd),
                  children: [
                    // Profile Section
                    Center(
                      child: Column(
                        children: [
                          InitialsAvatar(name: customer.name, size: 80),
                          const SizedBox(height: SaaSTheme.spaceMd),
                          Text(customer.name, style: SaaSTheme.headingSmall),
                          const SizedBox(height: SaaSTheme.spaceXs),
                          Text(customer.phoneNumber, style: SaaSTheme.bodySmall),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: SaaSTheme.spaceLg),
                    
                    // Stats Grid
                    Row(
                      children: [
                        _buildStatItem('Tickets', '${customerTickets.length}', SaaSTheme.primary),
                        _buildStatItem('Paid', '₹${customer.totalPaid.toStringAsFixed(0)}', SaaSTheme.success),
                        _buildStatItem('Profit', '₹${customer.totalProfit.toStringAsFixed(0)}', SaaSTheme.warning),
                      ],
                    ),
                    
                    const SizedBox(height: SaaSTheme.spaceLg),
                    
                    // Pending Amount
                    if (customer.totalPending > 0)
                      Container(
                        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
                        decoration: BoxDecoration(
                          color: SaaSTheme.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                          border: Border.all(color: SaaSTheme.warning.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning, color: SaaSTheme.warning, size: 20),
                            const SizedBox(width: SaaSTheme.spaceSm),
                            Expanded(
                              child: Text(
                                'Pending: ₹${customer.totalPending.toStringAsFixed(0)}',
                                style: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.warning),
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    const SizedBox(height: SaaSTheme.spaceLg),
                    
                    // Recent Tickets
                    SectionHeader(
                      title: 'Recent Tickets',
                      icon: Icons.history,
                    ),
                    const SizedBox(height: SaaSTheme.spaceSm),
                    
                    if (customerTickets.isEmpty)
                      const EmptyState(
                        icon: Icons.confirmation_number,
                        title: 'No tickets yet',
                      )
                    else
                      ...customerTickets.take(5).map((ticket) => _buildTicketTile(ticket)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: SaaSTheme.spaceSm),
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
        child: Column(
          children: [
            Text(value, style: SaaSTheme.numberMedium.copyWith(color: color)),
            Text(label, style: SaaSTheme.caption),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketTile(Ticket ticket) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SaaSTheme.spaceSm),
      child: SaaSCard(
        padding: const EdgeInsets.all(SaaSTheme.spaceSm),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceSm),
              decoration: BoxDecoration(
                color: _getStatusColor(ticket.status).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
              ),
              child: Icon(
                _getStatusIcon(ticket.status),
                size: 16,
                color: _getStatusColor(ticket.status),
              ),
            ),
            const SizedBox(width: SaaSTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ticket.pnrNumber, style: SaaSTheme.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                  Text('${ticket.fromStation} → ${ticket.toStation}', style: SaaSTheme.caption),
                ],
              ),
            ),
            Text(
              '₹${ticket.paid.toStringAsFixed(0)}',
              style: SaaSTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked: return Icons.check_circle;
      case TicketStatus.pendingPayment: return Icons.pending;
      case TicketStatus.partialPaid: return Icons.pending_actions;
      case TicketStatus.completed: return Icons.done_all;
      case TicketStatus.cancelled: return Icons.cancel;
    }
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked: return SaaSTheme.success;
      case TicketStatus.pendingPayment: 
      case TicketStatus.partialPaid: return SaaSTheme.warning;
      case TicketStatus.completed: return SaaSTheme.primary;
      case TicketStatus.cancelled: return SaaSTheme.error;
    }
  }

  void _showAddCustomer(BuildContext context) {
    // TODO: Navigate to add customer screen
  }
}