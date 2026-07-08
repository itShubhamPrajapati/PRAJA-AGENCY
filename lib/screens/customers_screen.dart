import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../widgets/widgets.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';
import '../utils/formatters.dart';
import 'customer_profile_screen.dart';

/// Customers screen for managing customers
/// REDESIGN: Premium dark theme with sections
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      // REDESIGN: Premium app bar with gradient
      appBar: AppBar(
        backgroundColor: const Color(0xFF121218),
        elevation: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search customers...',
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  context.read<AppProvider>().searchCustomers(value);
                },
              )
            : Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.people, size: 20, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Customers',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.white),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  context.read<AppProvider>().loadCustomers();
                }
              });
            },
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.customers.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline,
              title: 'No Customers Yet',
              subtitle: 'Add your first customer to get started',
              actionLabel: 'Add Customer',
              onAction: () => _showAddCustomerDialog(context),
            );
          }

          // REDESIGN: Statistics header
          return CustomScrollView(
            slivers: [
              // Stats header
              SliverToBoxAdapter(
                child: _buildStatsHeader(provider),
              ),
              // Customer list
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final customer = provider.customers[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildPremiumCustomerCard(customer),
                      );
                    },
                    childCount: provider.customers.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      // REDESIGN: Premium FAB
      floatingActionButton: Container(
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
        child: FloatingActionButton(
          heroTag: 'customers_fab',
          onPressed: () => _showAddCustomerDialog(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.person_add, color: Colors.white),
        ),
      ),
    );
  }

  /// REDESIGN: Premium stats header
  Widget _buildStatsHeader(AppProvider provider) {
    final totalCustomers = provider.customers.length;
    final totalPending = provider.customers.fold<double>(0, (sum, c) => sum + c.totalPending);
    final totalProfit = provider.customers.fold<double>(0, (sum, c) => sum + c.totalProfit);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1E2E), Color(0xFF2D2D44)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _buildStatItem(
            icon: Icons.people,
            value: '$totalCustomers',
            label: 'Customers',
            color: const Color(0xFF3B82F6),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey.withValues(alpha: 0.3),
          ),
          const SizedBox(width: 16),
          _buildStatItem(
            icon: Icons.schedule,
            value: CurrencyFormatter.formatCurrencyNoDecimals(totalPending),
            label: 'Pending',
            color: const Color(0xFFF59E0B),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey.withValues(alpha: 0.3),
          ),
          const SizedBox(width: 16),
          _buildStatItem(
            icon: Icons.trending_up,
            value: CurrencyFormatter.formatCurrencyNoDecimals(totalProfit),
            label: 'Profit',
            color: const Color(0xFF10B981),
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
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.labelLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: AppTypography.captionSmall.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  /// REDESIGN: Premium customer card
  Widget _buildPremiumCustomerCard(Customer customer) {
    // Get customer initials for avatar
    final initials = customer.name.isNotEmpty 
        ? customer.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
        : '?';

    return GestureDetector(
      onTap: () {
        HapticUtil.light();
        _showCustomerDetails(context, customer);
      },
      onLongPress: () => _showCustomerOptions(context, customer),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF2D2D3A),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Avatar with gradient
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Customer info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.name,
                    style: AppTypography.bodyLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (customer.phoneNumber.isNotEmpty)
                    Row(
                      children: [
                        Icon(Icons.phone, size: 12, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          customer.phoneNumber,
                          style: AppTypography.captionSmall.copyWith(
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            // Financial summary
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.formatCurrencyNoDecimals(customer.totalPending),
                  style: AppTypography.labelLarge.copyWith(
                    color: customer.totalPending > 0 
                        ? const Color(0xFFF59E0B) 
                        : const Color(0xFF10B981),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  customer.totalPending > 0 ? 'Pending' : 'Settled',
                  style: AppTypography.captionSmall.copyWith(
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: Colors.grey[600]),
          ],
        ),
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context, [Customer? customer]) {
    final isEditing = customer != null;
    final nameController = TextEditingController(text: customer?.name ?? '');
    final phoneController = TextEditingController(text: customer?.phoneNumber ?? '');
    final notesController = TextEditingController(text: customer?.notes ?? '');
    final aadharController = TextEditingController(text: customer?.aadharNumber ?? '');
    DateTime? selectedDateOfBirth = customer?.dateOfBirth;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Edit Customer' : 'Add Customer'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone),
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final cleanPhone = value.replaceAll(RegExp(r'\D'), '');
                    if (cleanPhone.length != 10) {
                      return 'Phone must be exactly 10 digits';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: aadharController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Aadhar Number (Optional)',
                  prefixIcon: Icon(Icons.badge),
                  hintText: '12-digit Aadhar number',
                ),
              ),
              const SizedBox(height: 16),
              // Date of Birth field
              StatefulBuilder(
                builder: (context, setDialogState) {
                  return InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDateOfBirth ?? DateTime(1990),
                        firstDate: DateTime(1950),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setDialogState(() {
                          selectedDateOfBirth = picked;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date of Birth (Optional)',
                        prefixIcon: Icon(Icons.cake),
                      ),
                      child: Text(
                        selectedDateOfBirth != null
                            ? '${selectedDateOfBirth!.day}/${selectedDateOfBirth!.month}/${selectedDateOfBirth!.year}'
                            : 'Select date',
                        style: TextStyle(
                          color: selectedDateOfBirth != null ? null : Colors.grey,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  prefixIcon: Icon(Icons.note),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Validate form
              final name = nameController.text.trim();
              final phone = phoneController.text.trim();
              final notes = notesController.text.trim();
              final aadhar = aadharController.text.trim();
              
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter customer name')),
                );
                return;
              }
              
              // Validate phone if provided
              if (phone.isNotEmpty) {
                final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
                if (cleanPhone.length != 10) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Phone must be exactly 10 digits')),
                  );
                  return;
                }
              }
              
              // Validate Aadhar if provided (must be 12 digits)
              if (aadhar.isNotEmpty) {
                final cleanAadhar = aadhar.replaceAll(RegExp(r'\D'), '');
                if (cleanAadhar.length != 12) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Aadhar must be exactly 12 digits')),
                  );
                  return;
                }
              }

              final provider = context.read<AppProvider>();
              
              if (isEditing) {
                final updated = customer.copyWith(
                  name: nameController.text.trim(),
                  phoneNumber: phoneController.text.trim(),
                  notes: notesController.text.trim(),
                  aadharNumber: aadhar.isEmpty ? null : aadhar,
                  dateOfBirth: selectedDateOfBirth,
                );
                await provider.updateCustomer(updated);
              } else {
                final newCustomer = Customer(
                  name: nameController.text.trim(),
                  phoneNumber: phoneController.text.trim(),
                  notes: notesController.text.trim(),
                  aadharNumber: aadhar.isEmpty ? null : aadhar,
                  dateOfBirth: selectedDateOfBirth,
                );
                await provider.addCustomer(newCustomer);
                
                // Haptic feedback for success
                HapticUtil.medium();
              }

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isEditing ? 'Customer updated' : 'Customer added'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            },
            child: Text(isEditing ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _showCustomerDetails(BuildContext context, Customer customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CustomerProfileScreen(customerId: customer.id),
      ),
    );
  }

  void _buildLedgerItem(String label, String value, Color color) {}

  void _showCustomerOptions(BuildContext context, Customer customer) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                _showAddCustomerDialog(context, customer);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: AppTheme.errorColor),
              title: const Text('Delete', style: TextStyle(color: AppTheme.errorColor)),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteCustomer(context, customer);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteCustomer(BuildContext context, Customer customer) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Customer'),
        content: Text('Are you sure you want to delete ${customer.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            onPressed: () async {
              await context.read<AppProvider>().deleteCustomer(customer.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Customer deleted'),
                    backgroundColor: AppTheme.errorColor,
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
