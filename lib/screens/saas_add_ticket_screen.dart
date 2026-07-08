import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/saas_theme.dart';
import '../widgets/saas_components.dart';
import '../widgets/saas_inputs.dart';
import '../models/models.dart';
import '../services/ticket_service.dart';

/// Redesigned Add Ticket Screen - SaaS Style
class SaaSAddTicketScreen extends StatefulWidget {
  const SaaSAddTicketScreen({super.key});

  @override
  State<SaaSAddTicketScreen> createState() => _SaaSAddTicketScreenState();
}

class _SaaSAddTicketScreenState extends State<SaaSAddTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _customerNameController = TextEditingController();
  final _fromStationController = TextEditingController();
  final _toStationController = TextEditingController();
  final _pnrController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _notesController = TextEditingController();
  
  // State
  Customer? _selectedCustomer;
  DateTime _selectedDate = DateTime.now();
  TicketType _selectedTicketType = TicketType.sleeper;
  TicketStatus _selectedStatus = TicketStatus.booked;
  
  // Live calculations
  double _profit = 0;
  double _pending = 0;
  bool _isProfit = true;

  @override
  void dispose() {
    _customerNameController.dispose();
    _fromStationController.dispose();
    _toStationController.dispose();
    _pnrController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _calculateProfit() {
    final costPrice = double.tryParse(_costPriceController.text) ?? 0;
    final sellingPrice = double.tryParse(_sellingPriceController.text) ?? 0;
    
    setState(() {
      _profit = sellingPrice - costPrice;
      _isProfit = _profit >= 0;
      
      if (sellingPrice >= costPrice) {
        _pending = 0;
      } else {
        _pending = costPrice - sellingPrice;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaaSTheme.background,
      appBar: AppBar(
        title: const Text('Add Ticket'),
        backgroundColor: SaaSTheme.surface,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(SaaSTheme.spaceMd),
          children: [
            // Customer Selection
            _buildSectionCard(
              title: 'Customer',
              icon: Icons.person,
              child: _buildCustomerSelection(),
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Travel Info
            _buildSectionCard(
              title: 'Travel Details',
              icon: Icons.train,
              child: Column(
                children: [
                  SaaSInputField(
                    label: 'From Station',
                    controller: _fromStationController,
                    prefixIcon: const Icon(Icons.trip_origin, size: 20),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter source station';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  SaaSInputField(
                    label: 'To Station',
                    controller: _toStationController,
                    prefixIcon: const Icon(Icons.location_on, size: 20),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter destination station';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  SaaSDatePicker(
                    label: 'Travel Date',
                    selectedDate: _selectedDate,
                    onDateSelected: (date) {
                      setState(() => _selectedDate = date);
                    },
                    firstDate: DateTime.now(),
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  _buildTicketTypeSelector(),
                ],
              ),
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Pricing Section
            _buildSectionCard(
              title: 'Pricing',
              icon: Icons.currency_rupee,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CurrencyInputField(
                          label: 'Cost Price',
                          controller: _costPriceController,
                          onChanged: (_) => _calculateProfit(),
                        ),
                      ),
                      const SizedBox(width: SaaSTheme.spaceMd),
                      Expanded(
                        child: CurrencyInputField(
                          label: 'Selling Price',
                          controller: _sellingPriceController,
                          onChanged: (_) => _calculateProfit(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  _buildProfitIndicator(),
                ],
              ),
            ),
            
            const SizedBox(height: SaaSTheme.spaceMd),
            
            // Extra Info
            _buildSectionCard(
              title: 'Additional Info',
              icon: Icons.note,
              child: Column(
                children: [
                  SaaSInputField(
                    label: 'PNR Number',
                    controller: _pnrController,
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  SaaSInputField(
                    label: 'Notes',
                    controller: _notesController,
                    maxLines: 3,
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  _buildStatusToggle(),
                ],
              ),
            ),
            
            const SizedBox(height: SaaSTheme.spaceXl),
            
            // Submit Button
            SaaSButton(
              label: 'Create Ticket',
              isExpanded: true,
              icon: Icons.check,
              onPressed: _submitForm,
            ),
            
            const SizedBox(height: SaaSTheme.spaceXl),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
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
                child: Icon(icon, size: 20, color: SaaSTheme.primary),
              ),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(title, style: SaaSTheme.subheading),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          child,
        ],
      ),
    );
  }

  Widget _buildCustomerSelection() {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Existing customer dropdown
            DropdownButtonFormField<Customer>(
              value: _selectedCustomer,
              decoration: InputDecoration(
                hintText: 'Select Customer',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                ),
              ),
              items: [
                const DropdownMenuItem<Customer>(
                  value: null,
                  child: Text('Add New Customer'),
                ),
                ...provider.customers.map((customer) {
                  return DropdownMenuItem(
                    value: customer,
                    child: Text(customer.name),
                  );
                }),
              ],
              onChanged: (value) {
                if (value == null) {
                  _showAddCustomerDialog(context);
                } else {
                  setState(() => _selectedCustomer = value);
                  _customerNameController.text = value.name;
                }
              },
            ),
            
            const SizedBox(height: SaaSTheme.spaceSm),
            
            // Or add new
            InkWell(
              onTap: () => _showAddCustomerDialog(context),
              child: Row(
                children: [
                  Icon(Icons.add, size: 16, color: SaaSTheme.primary),
                  const SizedBox(width: SaaSTheme.spaceXs),
                  Text(
                    'Add New Customer',
                    style: SaaSTheme.bodySmall.copyWith(color: SaaSTheme.primary),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTicketTypeSelector() {
    final types = [
      (TicketType.sleeper, 'Sleeper', Icons.airline_seat_flat),
      (TicketType.ac2Tier, 'AC 2 Tier', Icons.airline_seat_recline_normal),
      (TicketType.ac3Tier, 'AC 3 Tier', Icons.airline_seat_recline_extra),
      (TicketType.general, 'General', Icons.emoji_transportation),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ticket Type', style: SaaSTheme.caption),
        const SizedBox(height: SaaSTheme.spaceSm),
        Wrap(
          spacing: SaaSTheme.spaceSm,
          runSpacing: SaaSTheme.spaceSm,
          children: types.map((type) {
            final isSelected = _selectedTicketType == type.$1;
            return GestureDetector(
              onTap: () => setState(() => _selectedTicketType = type.$1),
              child: AnimatedContainer(
                duration: SaaSTheme.animationFast,
                padding: const EdgeInsets.symmetric(
                  horizontal: SaaSTheme.spaceMd,
                  vertical: SaaSTheme.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? SaaSTheme.primary.withValues(alpha: 0.1)
                      : SaaSTheme.surface,
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                  border: Border.all(
                    color: isSelected ? SaaSTheme.primary : SaaSTheme.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      type.$3,
                      size: 16,
                      color: isSelected ? SaaSTheme.primary : SaaSTheme.textSecondary,
                    ),
                    const SizedBox(width: SaaSTheme.spaceXs),
                    Text(
                      type.$2,
                      style: SaaSTheme.bodySmall.copyWith(
                        color: isSelected ? SaaSTheme.primary : SaaSTheme.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildProfitIndicator() {
    return AnimatedContainer(
      duration: SaaSTheme.animationNormal,
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: _isProfit
            ? SaaSTheme.success.withValues(alpha: 0.1)
            : (_profit < 0
                ? SaaSTheme.error.withValues(alpha: 0.1)
                : SaaSTheme.warning.withValues(alpha: 0.1)),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        border: Border.all(
          color: _isProfit
              ? SaaSTheme.success.withValues(alpha: 0.3)
              : (_profit < 0
                  ? SaaSTheme.error.withValues(alpha: 0.3)
                  : SaaSTheme.warning.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: SaaSTheme.animationFast,
            child: Icon(
              _isProfit
                  ? Icons.trending_up
                  : (_profit < 0 ? Icons.trending_down : Icons.pending),
              key: ValueKey(_isProfit),
              color: _isProfit
                  ? SaaSTheme.success
                  : (_profit < 0 ? SaaSTheme.error : SaaSTheme.warning),
            ),
          ),
          const SizedBox(width: SaaSTheme.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isProfit
                      ? 'Profit'
                      : (_profit < 0 ? 'Loss' : 'Pending'),
                  style: SaaSTheme.caption,
                ),
                AnimatedSwitcher(
                  duration: SaaSTheme.animationFast,
                  child: Text(
                    '${_isProfit ? '+' : ''}₹${_profit.abs().toStringAsFixed(0)}',
                    key: ValueKey(_profit),
                    style: SaaSTheme.numberMedium.copyWith(
                      color: _isProfit
                          ? SaaSTheme.success
                          : (_profit < 0 ? SaaSTheme.error : SaaSTheme.warning),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_pending > 0)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SaaSTheme.spaceSm,
                vertical: SaaSTheme.spaceXs,
              ),
              decoration: BoxDecoration(
                color: SaaSTheme.warning.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
              ),
              child: Text(
                'Pending: ₹${_pending.toStringAsFixed(0)}',
                style: SaaSTheme.caption.copyWith(color: SaaSTheme.warning),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusToggle() {
    return Row(
      children: [
        Text('Status', style: SaaSTheme.caption),
        const Spacer(),
        SegmentedButton<TicketStatus>(
          segments: const [
            ButtonSegment(value: TicketStatus.booked, label: Text('Booked')),
            ButtonSegment(value: TicketStatus.pendingPayment, label: Text('Pending')),
          ],
          selected: {_selectedStatus},
          onSelectionChanged: (Set<TicketStatus> selection) {
            setState(() => _selectedStatus = selection.first);
          },
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }

  void _showAddCustomerDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Customer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: SaaSTheme.spaceSm),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Phone'),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && phoneController.text.isNotEmpty) {
                final customer = Customer(
                  name: nameController.text,
                  phoneNumber: phoneController.text,
                );
                context.read<AppProvider>().addCustomer(customer);
                setState(() => _selectedCustomer = customer);
                _customerNameController.text = nameController.text;
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    final costPrice = double.tryParse(_costPriceController.text) ?? 0;
    final sellingPrice = double.tryParse(_sellingPriceController.text) ?? 0;
    
    final ticket = Ticket(
      customerId: _selectedCustomer?.id ?? '',
      customerName: _selectedCustomer?.name ?? _customerNameController.text,
      bookingId: '',
      travelDate: _selectedDate,
      travelTime: '10:00',
      fromStation: _fromStationController.text,
      toStation: _toStationController.text,
      pnrNumber: _pnrController.text,
      ticketType: _selectedTicketType,
      status: _selectedStatus,
      ticketPrice: costPrice,
      customerPaid: sellingPrice,
    );

    await context.read<AppProvider>().addTicket(ticket);
    
    if (mounted) {
      showSaaSToast(context, 'Ticket created successfully!', ToastType.success);
      Navigator.pop(context);
    }
  }
}