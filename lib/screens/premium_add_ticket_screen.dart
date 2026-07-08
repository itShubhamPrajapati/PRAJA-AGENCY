import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/services.dart';
import '../services/pnr_service.dart';
import '../models/pnr_model.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';
import '../widgets/forms/premium_form_components.dart';
import '../widgets/station_autocomplete.dart';
import '../widgets/travel_details_card.dart';
import '../widgets/passenger_selector_sheet.dart';
import 'add_customer_screen.dart';
import 'search_select_screen.dart';

class PremiumAddTicketScreen extends StatefulWidget {
  const PremiumAddTicketScreen({super.key});

  @override
  State<PremiumAddTicketScreen> createState() => _PremiumAddTicketScreenState();
}

class _PremiumAddTicketScreenState extends State<PremiumAddTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _customerNameController = TextEditingController();
  final _fromStationController = TextEditingController();
  final _toStationController = TextEditingController();
  final _pnrController = TextEditingController();
  final _ticketPriceController = TextEditingController();
  final _amountReceivedController = TextEditingController();
  final _notesController = TextEditingController();

  double _displayPending = 0;
  double _displayProfit = 0;
  double _profitMargin = 0;
  bool _isFullyPaid = false;
  bool _isSubmitting = false;

  double get _totalPrice {
    return double.tryParse(_ticketPriceController.text) ?? 0;
  }

  void _calculateProfit() {
    if (!mounted) return;
    final totalPrice = _totalPrice;
    final amountReceived = double.tryParse(_amountReceivedController.text) ?? 0;
    
    setState(() {
      if (amountReceived >= totalPrice && totalPrice > 0) {
        _displayPending = 0;
        _displayProfit = amountReceived - totalPrice;
        _profitMargin = (_displayProfit / totalPrice) * 100;
        _isFullyPaid = _displayProfit == 0;
      } else {
        _displayPending = totalPrice - amountReceived;
        _displayProfit = 0;
        _profitMargin = 0;
        _isFullyPaid = false;
      }
    });
  }

  Future<void> _openCustomerSearch(List<Customer> customers) async {
    final selected = await Navigator.push<Customer>(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => SearchSelectScreen<Customer>(
          items: customers,
          title: 'Select Customer',
          label: (c) => c.name,
          searchHint: 'Search customers...',
          selectedItem: _selectedCustomer,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedCustomer = selected;
        _customerNameController.text = selected.name;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Selected: ${selected.name}'),
          backgroundColor: AppTheme.successColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openWalletSearch(List<BookingId> bookingIds) async {
    final selected = await Navigator.push<BookingId>(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => SearchSelectScreen<BookingId>(
          items: bookingIds,
          title: 'Select Wallet',
          label: (b) => b.name,
          searchHint: 'Search wallets...',
          selectedItem: _selectedBookingId,
          itemBuilder: (item, isSelected) => _buildWalletItem(item, isSelected),
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedBookingId = selected;
      });
      if (selected.isLowBalance) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Low balance: ₹${selected.balance.toStringAsFixed(0)}'),
            backgroundColor: AppTheme.warningColor,
          ),
        );
      }
    }
  }

  Widget _buildWalletItem(BookingId item, bool isSelected) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected 
            ? AppTheme.primaryColor.withValues(alpha: 0.15)
            : AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected 
              ? AppTheme.primaryColor 
              : Colors.grey[800]!.withValues(alpha: 0.3),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context, item);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: TextStyle(
                          color: isSelected ? AppTheme.primaryColor : Colors.white,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Balance: ₹${item.balance.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.isLowBalance
                        ? AppTheme.warningColor.withValues(alpha: 0.2)
                        : AppTheme.successColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '₹${item.balance.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: item.isLowBalance ? AppTheme.warningColor : AppTheme.successColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isSelected ? Icons.check_circle : Icons.arrow_forward_ios,
                  color: isSelected ? AppTheme.primaryColor : Colors.grey[600],
                  size: isSelected ? 22 : 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Customer? _selectedCustomer;
  BookingId? _selectedBookingId;
  TicketType _selectedTicketType = TicketType.sleeper;
  IrctcStatus _selectedIrctcStatus = IrctcStatus.cnf;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  bool _isQuickAdd = false;
  List<Passenger> _passengers = [];
  bool _isScanning = false;

  late final PnrController pnrServiceController;
  bool _pnrAutoFillAttempted = false;

  @override
  void initState() {
    super.initState();
    pnrServiceController = PnrController();
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _fromStationController.dispose();
    _toStationController.dispose();
    _pnrController.dispose();
    _ticketPriceController.dispose();
    _amountReceivedController.dispose();
    _notesController.dispose();
    pnrServiceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final customers = provider.customers;
    final bookingIds = provider.bookingIds;

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBackground,
        elevation: 0,
        title: Text(
          'Add Ticket',
          style: AppTypography.headingMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: _isScanning
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryColor,
                    ),
                  )
                : const Icon(Icons.document_scanner, color: AppTheme.primaryColor),
            onPressed: _isScanning ? null : _scanTicket,
          ),
          TextButton.icon(
            onPressed: () => setState(() => _isQuickAdd = !_isQuickAdd),
            icon: Icon(
              _isQuickAdd ? Icons.list : Icons.flash_on,
              size: 18,
              color: AppTheme.primaryColor,
            ),
            label: Text(
              _isQuickAdd ? 'Full' : 'Quick',
              style: const TextStyle(color: AppTheme.primaryColor),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildCustomerSection(customers),
            const SizedBox(height: 16),
            _buildTravelSection(),
            const SizedBox(height: 16),
            _buildPricingSection(),
            const SizedBox(height: 16),
            _buildBookingIdSection(bookingIds),
            const SizedBox(height: 16),
            _buildTicketDetailsSection(),
            const SizedBox(height: 16),
            _buildPassengersSection(),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomSheet: _buildSubmitButton(provider),
    );
  }

  Widget _buildCustomerSection(List<Customer> customers) {
    return SectionCard(
      title: 'Customer',
      icon: Icons.person,
      children: [
        if (_isQuickAdd)
          PremiumTextField(
            controller: _customerNameController,
            label: 'Customer Name',
            prefixIcon: Icons.person,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Enter customer name';
              }
              return null;
            },
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _openCustomerSearch(customers),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.darkSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.grey[800]!.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.person, color: Colors.grey[400], size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _selectedCustomer?.name ?? 'Select Customer',
                            style: TextStyle(
                              color: _selectedCustomer != null 
                                  ? Colors.white 
                                  : Colors.grey[500],
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, color: Colors.grey[600], size: 16),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ActionButton(
                label: 'New',
                icon: Icons.person_add,
                color: AppTheme.successColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
                ),
              ),
            ],
          ),
          if (customers.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildRecentCustomers(customers),
          ],
        ],
      ],
    );
  }

  Widget _buildRecentCustomers(List<Customer> customers) {
    final recent = customers.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent',
          style: TextStyle(
            color: Colors.grey[500],
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: recent.map((customer) {
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCustomer = customer;
                  _customerNameController.text = customer.name;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _selectedCustomer?.id == customer.id
                        ? AppTheme.primaryColor
                        : Colors.grey[700]!.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  customer.name,
                  style: TextStyle(
                    color: _selectedCustomer?.id == customer.id
                        ? AppTheme.primaryColor
                        : Colors.grey[300],
                    fontSize: 12,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTravelSection() {
    return TravelDetailsCard(
      fromStation: _fromStationController.text,
      toStation: _toStationController.text,
      travelDate: _selectedDate,
      travelTime: _selectedTime,
      onFromStationChanged: (value) {
        setState(() {
          _fromStationController.text = value;
        });
      },
      onToStationChanged: (value) {
        setState(() {
          _toStationController.text = value;
        });
      },
      onDateTap: _selectDate,
      onTimeTap: _selectTime,
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (time != null) {
      setState(() => _selectedTime = time);
    }
  }

  Widget _buildPricingSection() {
    return SectionCard(
      title: 'Pricing',
      icon: Icons.currency_rupee,
      children: [
        Row(
          children: [
            Expanded(
              child: PremiumTextField(
                controller: _ticketPriceController,
                label: 'Cost Price',
                prefixIcon: Icons.shopping_cart,
                keyboardType: TextInputType.number,
                onChanged: (_) => _calculateProfit(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter cost';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Invalid amount';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PremiumTextField(
                controller: _amountReceivedController,
                label: 'Selling Price',
                prefixIcon: Icons.sell,
                keyboardType: TextInputType.number,
                onChanged: (_) => _calculateProfit(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ProfitBox(
          profit: _displayProfit,
          margin: _profitMargin,
          isFullyPaid: _isFullyPaid,
        ),
      ],
    );
  }

  Widget _buildBookingIdSection(List<BookingId> bookingIds) {
    return SectionCard(
      title: 'Booking ID',
      icon: Icons.account_balance_wallet,
      children: [
        if (bookingIds.isEmpty)
          InfoCard(
            title: 'No Booking ID Found',
            subtitle: 'Create a booking ID in Wallet to track payments',
            icon: Icons.info_outline,
            color: AppTheme.warningColor,
            actionLabel: 'Create',
            onAction: () {},
          )
        else
          GestureDetector(
            onTap: () => _openWalletSearch(bookingIds),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.darkSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.grey[800]!.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.account_balance_wallet, color: Colors.grey[400], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedBookingId?.name ?? 'Select Wallet',
                      style: TextStyle(
                        color: _selectedBookingId != null ? Colors.white : Colors.grey[500],
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (_selectedBookingId != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _selectedBookingId!.isLowBalance
                            ? AppTheme.warningColor.withValues(alpha: 0.2)
                            : AppTheme.successColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '₹${_selectedBookingId!.balance.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: _selectedBookingId!.isLowBalance 
                              ? AppTheme.warningColor 
                              : AppTheme.successColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios, color: Colors.grey[600], size: 16),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTicketDetailsSection() {
    return SectionCard(
      title: 'Ticket Details',
      icon: Icons.confirmation_number,
      children: [
        PremiumDropdown<TicketType>(
          value: _selectedTicketType,
          label: 'Ticket Type',
          prefixIcon: Icons.airline_seat_recline_normal,
          items: TicketType.values.map((type) => DropdownMenuItem(
            key: ValueKey(type.name),
            value: type,
            child: Text(type.displayName, style: const TextStyle(color: Colors.white)),
          )).toList(),
          onChanged: (type) {
            if (type != null) {
              setState(() => _selectedTicketType = type);
            }
          },
        ),
        const SizedBox(height: 16),
        Text(
          'IRCTC Status',
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        IrctcStatusChips(
          selected: _selectedIrctcStatus,
          onChanged: (status) => setState(() => _selectedIrctcStatus = status),
        ),
        const SizedBox(height: 16),
        _buildPnrAutoFillField(),
        const SizedBox(height: 16),
        PremiumTextField(
          controller: _notesController,
          label: 'Notes',
          prefixIcon: Icons.note,
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildPassengersSection() {
    return SectionCard(
      title: 'Passengers',
      icon: Icons.people,
      children: [
        PassengerCountBadge(
          count: _passengers.length,
          onAdd: () => _openPassengerSelector(),
          onQuickAdd: () => _openPassengerSelector(),
        ),
        if (_passengers.isNotEmpty) ...[
          const SizedBox(height: 16),
          ..._passengers.asMap().entries.map((entry) => PassengerCard(
            passenger: entry.value,
            index: entry.key,
            onEdit: () => _showAddPassengerDialog(index: entry.key),
            onDelete: () => _deletePassenger(entry.key),
          )),
        ],
      ],
    );
  }

  Widget _buildSubmitButton(AppProvider provider) {
    final profit = _displayProfit;
    final buttonText = profit > 0 
        ? 'Add Ticket • Profit ₹${profit.toStringAsFixed(0)}'
        : 'Add Ticket';

    return StickySubmitButton(
      label: buttonText,
      isLoading: _isSubmitting,
      onPressed: _isSubmitting ? null : () => _submitTicket(provider),
      backgroundColor: profit > 0 ? AppTheme.successColor : AppTheme.primaryColor,
    );
  }

  Future<void> _scanTicket() async {
    setState(() => _isScanning = true);
    try {
      final result = await OcrService.instance.scanTicket();
      if (!mounted) return;
      if (result.success && result.pnrNumber != null) {
        setState(() {
          if (result.pnrNumber != null) _pnrController.text = result.pnrNumber!;
          if (result.passengerName != null) _customerNameController.text = result.passengerName!;
          if (result.fromStation != null) _fromStationController.text = result.fromStation!;
          if (result.toStation != null) _toStationController.text = result.toStation!;
          if (result.travelDate != null) _selectedDate = result.travelDate!;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ticket scanned! Please verify details.'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _showAddPassengerDialog({int? index}) {
    final isEditing = index != null;
    final passenger = isEditing ? _passengers[index] : null;
    final nameController = TextEditingController(text: passenger?.name ?? '');
    final ageController = TextEditingController(text: passenger?.age.toString() ?? '');
    Gender selectedGender = passenger?.gender ?? Gender.male;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.darkCard,
          title: Text(
            isEditing ? 'Edit Passenger' : 'Add Passenger',
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PremiumTextField(
                controller: nameController,
                label: 'Name',
                prefixIcon: Icons.person,
              ),
              const SizedBox(height: 16),
              PremiumTextField(
                controller: ageController,
                label: 'Age',
                prefixIcon: Icons.cake,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              PremiumDropdown<Gender>(
                value: selectedGender,
                label: 'Gender',
                prefixIcon: Icons.wc,
                items: Gender.values.map((g) => DropdownMenuItem(
                  key: ValueKey(g.name),
                  value: g,
                  child: Text(g.displayName, style: const TextStyle(color: Colors.white)),
                )).toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => selectedGender = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final age = int.tryParse(ageController.text.trim()) ?? 0;
                if (name.isEmpty || age <= 0) return;
                setState(() {
                  if (isEditing) {
                    _passengers[index] = Passenger(id: _passengers[index].id, name: name, age: age, gender: selectedGender);
                  } else {
                    _passengers.add(Passenger(name: name, age: age, gender: selectedGender));
                  }
                });
                Navigator.pop(context);
              },
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickAddPassengersDialog() {
    final countController = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('Quick Add', style: TextStyle(color: Colors.white)),
        content: PremiumTextField(
          controller: countController,
          label: 'Number of Passengers',
          prefixIcon: Icons.group_add,
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
          ),
          ElevatedButton(
            onPressed: () {
              final count = int.tryParse(countController.text) ?? 0;
              if (count > 0 && count <= 10) {
                setState(() {
                  for (int i = 0; i < count; i++) {
                    _passengers.add(Passenger(
                      name: 'Passenger ${_passengers.length + 1}',
                      age: 25,
                      gender: Gender.male,
                    ));
                  }
                });
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _deletePassenger(int index) {
    setState(() => _passengers.removeAt(index));
  }

  void _openPassengerSelector() {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a customer first'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    final provider = context.read<AppProvider>();
    
    showModalBottomSheet<List<Passenger>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PassengerSelectorBottomSheet(
        customerId: _selectedCustomer!.id,
        customers: provider.customers,
      ),
    ).then((selectedPassengers) {
      if (selectedPassengers != null && selectedPassengers.isNotEmpty) {
        setState(() {
          _passengers.clear();
          _passengers.addAll(selectedPassengers);
        });
      }
    });
  }

  Future<void> _submitTicket(AppProvider provider) async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBookingId != null && _totalPrice > 0) {
      if (_selectedBookingId!.balance < _totalPrice) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Insufficient balance! Required: ₹${_totalPrice.toStringAsFixed(2)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      String customerId;
      String customerName;

      if (_selectedCustomer != null) {
        customerId = _selectedCustomer!.id;
        customerName = _selectedCustomer!.name;
      } else {
        final newCustomer = Customer(
          name: _customerNameController.text.trim(),
          phoneNumber: '',
        );
        await provider.addCustomer(newCustomer);
        customerId = newCustomer.id;
        customerName = newCustomer.name;
      }

      final timeString = '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

      final ticket = Ticket(
        customerId: customerId,
        customerName: customerName,
        bookingId: _selectedBookingId!.id,
        travelDate: _selectedDate,
        travelTime: timeString,
        fromStation: _fromStationController.text.trim(),
        toStation: _toStationController.text.trim(),
        pnrNumber: _pnrController.text.trim(),
        ticketType: _selectedTicketType,
        irctcStatus: _selectedIrctcStatus,
        ticketPrice: _totalPrice,
        customerPaid: double.tryParse(_amountReceivedController.text) ?? 0,
        totalAmount: _totalPrice,
        paidAmount: double.tryParse(_amountReceivedController.text) ?? 0,
        notes: _notesController.text.trim(),
        passengers: _passengers,
      );

      await provider.addTicket(ticket);

      if (_selectedBookingId != null && _totalPrice > 0) {
        await WalletService().deductMoney(
          bookingId: _selectedBookingId!.id,
          amount: _totalPrice,
          ticketId: ticket.id,
          description: 'Ticket booking - ${ticket.pnrNumber.isNotEmpty ? ticket.pnrNumber : "N/A"}',
          appProvider: provider,
        );
      }

      HapticUtil.medium();

      setState(() => _isSubmitting = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ticket added successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Widget _buildPnrAutoFillField() {
    return ListenableBuilder(
      listenable: pnrServiceController,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _pnrController,
              onChanged: (value) {
                if (value.length < 10) {
                  pnrServiceController.clear();
                  _pnrAutoFillAttempted = false;
                } else {
                  pnrServiceController.onPnrChanged(value);
                }
              },
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: InputDecoration(
                labelText: 'PNR Number',
                hintText: 'Enter 10-digit PNR (auto-fetch)',
                prefixIcon: const Icon(Icons.confirmation_number, color: Colors.grey),
                suffixIcon: _buildPnrSuffixIcon(),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: const Color(0xFF1E1E2A),
              ),
              style: const TextStyle(
                letterSpacing: 2,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (pnrServiceController.lastError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  pnrServiceController.lastError!.message,
                  style: const TextStyle(
                    color: AppTheme.errorColor,
                    fontSize: 12,
                  ),
                ),
              ),
            if (pnrServiceController.lastPnr != null && pnrServiceController.lastPnr!.isValid)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _buildPnrSuccessCard(pnrServiceController.lastPnr!),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPnrSuffixIcon() {
    if (pnrServiceController.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
        ),
      );
    }

    if (_pnrController.text.length == 10 && !pnrServiceController.isLoading) {
      return IconButton(
        icon: const Icon(Icons.search, color: AppTheme.primaryColor),
        onPressed: () {
          pnrServiceController.fetchPnr(_pnrController.text);
          _handlePnrAutoFill();
        },
        tooltip: 'Fetch PNR details',
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildPnrSuccessCard(PnrModel pnr) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.successColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppTheme.successColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pnr.sourceStation ?? "?"} → ${pnr.destinationStation ?? "?"}',
                  style: const TextStyle(
                    color: AppTheme.successColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${pnr.trainName ?? ""} • ${pnr.formattedDate}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.grey, size: 18),
            onPressed: () {
              pnrServiceController.clear();
              _pnrAutoFillAttempted = false;
            },
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  void _handlePnrAutoFill() {
    if (_pnrAutoFillAttempted) return;
    
    final pnrData = pnrServiceController.lastPnr;
    if (pnrData == null || !pnrData.isValid) return;
    
    _pnrAutoFillAttempted = true;
    
    if (!mounted) return;
    
    setState(() {
      if (pnrData.sourceStation != null && _fromStationController.text.isEmpty) {
        _fromStationController.text = pnrData.sourceStation!;
      }
      if (pnrData.destinationStation != null && _toStationController.text.isEmpty) {
        _toStationController.text = pnrData.destinationStation!;
      }
      if (pnrData.dateOfJourney != null) {
        _selectedDate = pnrData.dateOfJourney!;
      }
    });
    
    HapticUtil.light();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('PNR details auto-filled!'),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}