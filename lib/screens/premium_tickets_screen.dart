import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/firestore_service.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import 'premium_add_ticket_screen.dart';
import 'ticket_cancellation_screen.dart';

class PremiumTicketsScreen extends StatefulWidget {
  const PremiumTicketsScreen({super.key});

  @override
  State<PremiumTicketsScreen> createState() => _PremiumTicketsScreenState();
}

class _PremiumTicketsScreenState extends State<PremiumTicketsScreen> with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  String _selectedStatusFilter = 'all';
  String _selectedDateFilter = 'all';
  List<Ticket> _filteredTickets = [];
  bool _isInitialized = false;
  bool _isProcessingFilter = false;

  DocumentSnapshot? _lastTicketDocument;
  bool _isLoadingMore = false;
  bool _hasMoreTickets = true;
  List<Ticket> _cloudTickets = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
    _loadInitialCloudTickets();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialCloudTickets() async {
    try {
      final firestoreService = FirestoreService();
      final result = await firestoreService.fetchTicketsPage(limit: 20);
      setState(() {
        _cloudTickets = result.tickets;
        _lastTicketDocument = result.lastDocument;
        _hasMoreTickets = result.hasMore;
      });
    } catch (e) {
      debugPrint('Error loading cloud tickets: $e');
    }
  }

  Future<void> _loadMoreTickets() async {
    if (_isLoadingMore || !_hasMoreTickets) return;
    setState(() => _isLoadingMore = true);

    try {
      final firestoreService = FirestoreService();
      final result = await firestoreService.fetchTicketsPage(
        lastDocument: _lastTicketDocument,
        limit: 20,
      );

      final dbService = DatabaseService();
      for (var ticket in result.tickets) {
        await dbService.insertTicket(ticket, syncToCloud: false);
      }

      setState(() {
        _cloudTickets = [..._cloudTickets, ...result.tickets];
        _lastTicketDocument = result.lastDocument;
        _hasMoreTickets = result.hasMore;
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() => _isLoadingMore = false);
      debugPrint('Error loading more tickets: $e');
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreTickets();
    }
  }

  void _onSearchChanged() {
    if (_isInitialized && !_isProcessingFilter) {
      _isProcessingFilter = true;
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          final provider = context.read<AppProvider>();
          _applyAllFiltersFromProvider(provider.tickets);
          _isProcessingFilter = false;
        }
      });
    }
  }

  void _applyAllFilters() {
    final provider = context.read<AppProvider>();
    var tickets = provider.tickets.toList();

    // 1. Apply Search
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      tickets = tickets.where((t) =>
          t.customerName.toLowerCase().contains(query) ||
          t.pnrNumber.toLowerCase().contains(query) ||
          t.fromStation.toLowerCase().contains(query) ||
          t.toStation.toLowerCase().contains(query)).toList();
    }

    // 2. Apply Status Filter
    switch (_selectedStatusFilter) {
      case 'paid':
        tickets = tickets.where((t) => t.isFullyPaid && t.status != TicketStatus.cancelled).toList();
        break;
      case 'pending':
        tickets = tickets.where((t) => t.hasPendingPayment && t.status != TicketStatus.cancelled).toList();
        break;
      case 'cancelled':
        tickets = tickets.where((t) => t.status == TicketStatus.cancelled).toList();
        break;
      case 'all':
      default:
        break;
    }

    // 3. Apply Date Filter
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    switch (_selectedDateFilter) {
      case 'today':
        tickets = tickets.where((t) {
          return t.travelDate.isAfter(today.subtract(const Duration(seconds: 1))) &&
                 t.travelDate.isBefore(today.add(const Duration(days: 1)));
        }).toList();
        break;
      case 'week':
        final weekAgo = today.subtract(const Duration(days: 7));
        tickets = tickets.where((t) => t.travelDate.isAfter(weekAgo)).toList();
        break;
      case 'month':
        final monthAgo = DateTime(now.year, now.month - 1, now.day);
        tickets = tickets.where((t) => t.travelDate.isAfter(monthAgo)).toList();
        break;
      case 'all':
      default:
        break;
    }

    // Sort by travel date
    tickets.sort((a, b) => b.travelDate.compareTo(a.travelDate));

    if (mounted) {
      setState(() => _filteredTickets = tickets);
    }
  }

void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildFilterSheet(),
    );
  }

  Widget _buildFilterSheet() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Filters', style: AppTypography.headingSmall.copyWith(color: Colors.white)),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedStatusFilter = 'all';
                    _selectedDateFilter = 'all';
                  });
                  final provider = context.read<AppProvider>();
                  _applyAllFiltersFromProvider(provider.tickets);
                  Navigator.pop(context);
                },
                child: const Text('Reset', style: TextStyle(color: AppTheme.primaryColor)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Status', style: AppTypography.bodyMedium.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildFilterOption('all', 'All', _selectedStatusFilter),
              _buildFilterOption('paid', 'Paid', _selectedStatusFilter),
              _buildFilterOption('pending', 'Pending', _selectedStatusFilter),
              _buildFilterOption('cancelled', 'Cancelled', _selectedStatusFilter),
            ],
          ),
          const SizedBox(height: 20),
          Text('Date Range', style: AppTypography.bodyMedium.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildFilterOption('all', 'All Time', _selectedDateFilter),
              _buildFilterOption('today', 'Today', _selectedDateFilter),
              _buildFilterOption('week', 'This Week', _selectedDateFilter),
              _buildFilterOption('month', 'This Month', _selectedDateFilter),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                final provider = context.read<AppProvider>();
                _applyAllFiltersFromProvider(provider.tickets);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Apply Filters', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterOption(String value, String label, String currentFilter) {
    final isSelected = currentFilter == value;
    return ChoiceChip(
      label: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.grey)),
      selected: isSelected,
      backgroundColor: AppTheme.darkCard,
      selectedColor: AppTheme.primaryColor,
      onSelected: (selected) {
        if (_selectedStatusFilter == value || _selectedDateFilter == value) return;
        if (value == 'all' || value == 'paid' || value == 'pending' || value == 'cancelled') {
          setState(() => _selectedStatusFilter = value);
        } else {
          setState(() => _selectedDateFilter = value);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: _buildAppBar(),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          final allTickets = provider.tickets;
          
          if (!_isInitialized) {
            _isInitialized = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _applyAllFiltersFromProvider(allTickets);
            });
          } else {
            _applyAllFiltersFromProvider(allTickets);
          }
          
          return Column(
            children: [
              _buildSearchBar(),
              _buildFilterChips(),
              Expanded(
                child: _filteredTickets.isEmpty
                    ? _buildEmptyState()
                    : _buildTicketList(_filteredTickets),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  void _applyAllFiltersFromProvider(List<Ticket> allTickets) {
    var tickets = allTickets.toList();

    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      tickets = tickets.where((t) =>
          t.customerName.toLowerCase().contains(query) ||
          t.pnrNumber.toLowerCase().contains(query) ||
          t.fromStation.toLowerCase().contains(query) ||
          t.toStation.toLowerCase().contains(query)).toList();
    }

    switch (_selectedStatusFilter) {
      case 'paid':
        tickets = tickets.where((t) => t.isFullyPaid && t.status != TicketStatus.cancelled).toList();
        break;
      case 'pending':
        tickets = tickets.where((t) => t.hasPendingPayment && t.status != TicketStatus.cancelled).toList();
        break;
      case 'cancelled':
        tickets = tickets.where((t) => t.status == TicketStatus.cancelled).toList();
        break;
      case 'all':
      default:
        break;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    switch (_selectedDateFilter) {
      case 'today':
        tickets = tickets.where((t) {
          return t.travelDate.isAfter(today.subtract(const Duration(seconds: 1))) &&
                 t.travelDate.isBefore(today.add(const Duration(days: 1)));
        }).toList();
        break;
      case 'week':
        final weekAgo = today.subtract(const Duration(days: 7));
        tickets = tickets.where((t) => t.travelDate.isAfter(weekAgo)).toList();
        break;
      case 'month':
        final monthAgo = DateTime(now.year, now.month - 1, now.day);
        tickets = tickets.where((t) => t.travelDate.isAfter(monthAgo)).toList();
        break;
      case 'all':
      default:
        break;
    }

    tickets.sort((a, b) => b.travelDate.compareTo(a.travelDate));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _filteredTickets = tickets);
      }
    });
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.darkBackground,
      elevation: 0,
      title: Text(
        'Tickets',
        style: AppTypography.headingMedium.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.filter_list, color: Colors.grey),
          onPressed: () => _showFilterSheet(),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.1),
                  Colors.white.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.15),
                width: 1,
              ),
            ),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              onChanged: (_) {
                final provider = context.read<AppProvider>();
                _applyAllFiltersFromProvider(provider.tickets);
              },
              decoration: InputDecoration(
                hintText: 'Search tickets...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.6)),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.white.withOpacity(0.6)),
                        onPressed: () {
                          _searchController.clear();
                          final provider = context.read<AppProvider>();
                          _applyAllFiltersFromProvider(provider.tickets);
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Remove the old filter chips since we now use bottom sheet
  Widget _buildFilterChips() {
    return const SizedBox.shrink(); // Placeholder - using bottom sheet instead
  }

  Widget _buildTicketList(List<Ticket> tickets) {
    final displayTickets = _cloudTickets.isNotEmpty ? _cloudTickets : tickets;
    
    return RefreshIndicator(
      onRefresh: () async {
        final provider = context.read<AppProvider>();
        await provider.loadTickets();
        _applyAllFiltersFromProvider(provider.tickets);
        await _loadInitialCloudTickets();
      },
      color: AppTheme.primaryColor,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: displayTickets.length + (_hasMoreTickets ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= displayTickets.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primaryColor,
                ),
              ),
            );
          }
          final ticket = displayTickets[index];
          return _buildTicketCard(ticket);
        },
      ),
    );
  }

  Widget _buildTicketCard(Ticket ticket) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final statusColor = _getStatusColor(ticket.status);
    final irctcColor = _getIrctcStatusColor(ticket.irctcStatus);
    final pendingAmount = ticket.totalAmount - ticket.paidAmount;
    final isFullyPaid = pendingAmount <= 0;

    return GestureDetector(
      onTap: () => _showTicketDetails(ticket),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.12),
                  Colors.white.withOpacity(0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: statusColor.withOpacity(0.25),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Customer Name + Status Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          ticket.customerName,
                          style: AppTypography.headingSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // IRCTC Status Badge (CNF/RAC/WL)
                      if (ticket.pnrNumber.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: irctcColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: irctcColor.withOpacity(0.4),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            ticket.irctcStatus.displayName.toUpperCase(),
                            style: TextStyle(
                              color: irctcColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Route Row with elegant styling
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.trip_origin, size: 16, color: Colors.green[400]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ticket.fromStation,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.arrow_forward, size: 14, color: Colors.white.withOpacity(0.7)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ticket.toStation,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.location_on, size: 16, color: Colors.red[400]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Bottom Info Row: Date, PNR, Pending Amount
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Date & PNR
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 14, color: Colors.white.withOpacity(0.6)),
                          const SizedBox(width: 6),
                          Text(
                            dateFormat.format(ticket.travelDate),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 13,
                            ),
                          ),
                          if (ticket.pnrNumber.isNotEmpty) ...[
                            const SizedBox(width: 16),
                            Icon(Icons.confirmation_number, size: 14, color: Colors.white.withOpacity(0.6)),
                            const SizedBox(width: 6),
                            Text(
                              ticket.pnrNumber,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 13,
                                fontFamily: 'monospace',
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Pending Amount Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isFullyPaid
                                ? [const Color(0xFF10B981), const Color(0xFF059669)]
                                : [const Color(0xFFEF4444), const Color(0xFFDC2626)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: (isFullyPaid ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                                  .withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isFullyPaid ? Icons.check_circle : Icons.warning,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isFullyPaid
                                  ? 'Paid'
                                  : '₹${pendingAmount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Cancelled Badge if applicable
                  if (ticket.status == TicketStatus.cancelled)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFFEF4444).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cancel, size: 14, color: Color(0xFFEF4444)),
                          const SizedBox(width: 6),
                          Text(
                            'CANCELLED',
                            style: TextStyle(
                              color: const Color(0xFFEF4444).withOpacity(0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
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
      case TicketStatus.pendingPayment:
        return AppTheme.warningColor;
      case TicketStatus.cancelled:
        return AppTheme.errorColor;
      default:
        return Colors.grey;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            margin: const EdgeInsets.all(32),
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.1),
                  Colors.white.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withOpacity(0.15),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    size: 60,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'No tickets found',
                  style: AppTypography.headingSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedStatusFilter == 'all'
                      ? 'Add your first ticket to get started'
                      : 'Try a different filter',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton(
      heroTag: 'tickets_fab',
      backgroundColor: AppTheme.primaryColor,
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PremiumAddTicketScreen()),
        );
      },
      child: const Icon(Icons.add),
    );
  }

  void _showTicketDetails(Ticket ticket) {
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
    final statusColor = _getStatusColor(ticket.status);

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      ticket.customerName,
                      style: AppTypography.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ticket.status.name.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildDetailRow('From', ticket.fromStation),
              _buildDetailRow('To', ticket.toStation),
              _buildDetailRow('Travel Date', dateFormat.format(ticket.travelDate)),
              _buildDetailRow('Ticket Type', ticket.ticketType.displayName),
              _buildDetailRow('Amount', '₹${ticket.costPrice.toStringAsFixed(0)}'),
              _buildDetailRow('Paid', '₹${ticket.amountPaid.toStringAsFixed(0)}'),
              _buildProfitRow(ticket),
              _buildDetailRow('Pending', '₹${(ticket.sellingPrice - ticket.amountPaid).clamp(0, double.infinity).toStringAsFixed(0)}'),
              if (ticket.pnrNumber.isNotEmpty) ...[
                _buildDetailRow('PNR', ticket.pnrNumber),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getIrctcStatusColor(ticket.irctcStatus),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    ticket.irctcStatus.displayName,
                    style: AppTypography.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              if (ticket.passengers.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildPassengersSection(ticket.passengers),
              ],
_buildDetailRow('Created', dateFormat.format(ticket.createdAt)),
              const SizedBox(height: 24),
              if (ticket.status == TicketStatus.booked || ticket.status == TicketStatus.pendingPayment || ticket.status == TicketStatus.partialPaid) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFff4757),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.cancel, color: Colors.white),
                    label: const Text('Cancel Ticket', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
builder: (_) => TicketCancellationScreen(ticket: ticket),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.08),
              Colors.white.withOpacity(0.03),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: Colors.white.withOpacity(0.95),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getIrctcStatusColor(IrctcStatus status) {
    switch (status) {
      case IrctcStatus.cnf: return const Color(0xFF2ed573);
      case IrctcStatus.rac: return const Color(0xFFffa502);
      case IrctcStatus.wl: return const Color(0xFFff4757);
      case IrctcStatus.notAvailable: return Colors.grey;
    }
  }

  Widget _buildProfitRow(Ticket ticket) {
    final profit = ticket.amountPaid >= ticket.costPrice 
        ? ticket.amountPaid - ticket.costPrice 
        : 0.0;
    final isProfit = profit > 0;
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isProfit 
              ? const Color(0xFF10B981).withOpacity(0.15)
              : const Color(0xFF6B7280).withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isProfit 
                ? const Color(0xFF10B981).withOpacity(0.3)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Profit',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '₹${profit.toStringAsFixed(0)}',
              style: TextStyle(
                color: isProfit ? const Color(0xFF10B981) : Colors.white54,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassengersSection(List<Passenger> passengers) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Passengers',
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        ...passengers.map((p) => Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(Icons.person, color: Colors.white54, size: 16),
              const SizedBox(width: 8),
              Text(
                '${p.name} (${p.age})',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}
