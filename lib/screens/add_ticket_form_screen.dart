import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../utils/saas_theme.dart';
import '../../utils/haptic_util.dart';
import '../../services/wallet_service.dart';
import '../../widgets/saas_inputs.dart';

class AddTicketFormScreen extends StatefulWidget {
  final Ticket? ticket;
  
  const AddTicketFormScreen({super.key, this.ticket});

  @override
  State<AddTicketFormScreen> createState() => _AddTicketFormScreenState();
}

class _AddTicketFormScreenState extends State<AddTicketFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  
  final _customerNameController = TextEditingController();
  final _fromStationController = TextEditingController();
  final _toStationController = TextEditingController();
  final _pnrController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _notesController = TextEditingController();
  
  Customer? _selectedCustomer;
  BookingId? _selectedBookingId;
  TicketType _selectedTicketType = TicketType.sleeper;
  IrctcStatus _selectedIrctcStatus = IrctcStatus.cnf;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  
  bool _isExpandedCustomer = true;
  bool _isExpandedTravel = true;
  bool _isExpandedPricing = true;
  bool _isExpandedExtra = false;
  
  bool _isLoading = false;

  double get _profit {
    final cost = double.tryParse(_costPriceController.text) ?? 0;
    final selling = double.tryParse(_sellingPriceController.text) ?? 0;
    return selling - cost;
  }

  @override
  void initState() {
    super.initState();
    _costPriceController.addListener(_onPriceChanged);
    _sellingPriceController.addListener(_onPriceChanged);
  }

  void _onPriceChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _fromStationController.dispose();
    _toStationController.dispose();
    _pnrController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _notesController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _isValid {
    if (_selectedBookingId == null) return false;
    if (_customerNameController.text.trim().isEmpty) return false;
    if (_fromStationController.text.trim().isEmpty) return false;
    if (_toStationController.text.trim().isEmpty) return false;
    
    final cost = double.tryParse(_costPriceController.text) ?? 0;
    final selling = double.tryParse(_sellingPriceController.text) ?? 0;
    if (cost <= 0 || selling <= 0) return false;
    
    return true;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      showSaaSToast(context, 'Please fill required fields', ToastType.error);
      return;
    }

    if (_selectedBookingId == null) {
      showSaaSToast(context, 'Please select a wallet', ToastType.error);
      return;
    }

    final cost = double.tryParse(_costPriceController.text) ?? 0;
    final selling = double.tryParse(_sellingPriceController.text) ?? 0;
    
    if (cost <= 0 || selling <= 0) {
      showSaaSToast(context, 'Please enter valid prices', ToastType.error);
      return;
    }

    if (_selectedBookingId!.balance < cost) {
      showSaaSToast(
        context, 
        'Insufficient balance! Available: ₹${_selectedBookingId!.balance.toStringAsFixed(0)}',
        ToastType.error,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final provider = context.read<AppProvider>();
      
      String customerId;
      String customerName;
      
      if (_selectedCustomer != null) {
        customerId = _selectedCustomer!.id;
        customerName = _selectedCustomer!.name;
      } else {
        final name = _customerNameController.text.trim();
        final newCustomer = Customer(
          name: name,
          phoneNumber: '',
        );
        await provider.addCustomer(newCustomer);
        customerId = newCustomer.id;
        customerName = name;
      }

      final timeString =
          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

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
        totalAmount: cost,
        paidAmount: selling,
        notes: _notesController.text.trim(),
      );

      await provider.addTicket(ticket);

      await WalletService().deductMoney(
        bookingId: _selectedBookingId!.id,
        amount: cost,
        ticketId: ticket.id,
        description: 'Ticket booking - ${ticket.pnrNumber.isNotEmpty ? ticket.pnrNumber : "N/A"}',
        appProvider: provider,
      );

      HapticUtil.medium();
      
      if (mounted) {
        showSaaSToast(context, 'Ticket added successfully!', ToastType.success);
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        showSaaSToast(context, 'Failed to add ticket. Check network.', ToastType.error);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final customers = provider.customers;

    return Scaffold(
      backgroundColor: SaaSTheme.background,
      appBar: AppBar(
        backgroundColor: SaaSTheme.surface,
        elevation: 0,
        title: Text('Add Ticket', style: SaaSTheme.headingSmall),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.all(SaaSTheme.spaceMd),
          children: [
            _buildCustomerSection(customers),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildTravelDetailsSection(),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildPricingSection(),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildExtraDetailsSection(),
            const SizedBox(height: SaaSTheme.spaceLg),
            _buildSubmitButton(),
            const SizedBox(height: SaaSTheme.spaceLg),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, bool isExpanded, VoidCallback onToggle) {
    return InkWell(
      onTap: onToggle,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(SaaSTheme.radiusLg)),
      child: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              SaaSTheme.primary.withValues(alpha: 0.03),
              SaaSTheme.primary.withValues(alpha: 0.01),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(SaaSTheme.radiusLg)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: SaaSTheme.primary),
            const SizedBox(width: SaaSTheme.spaceSm),
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: SaaSTheme.caption.copyWith(
                  color: SaaSTheme.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: SaaSTheme.animationFast,
              child: const Icon(Icons.keyboard_arrow_down, size: 20, color: SaaSTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerSection(List<Customer> customers) {
    return Container(
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        children: [
          _buildSectionHeader('Customer', Icons.person, _isExpandedCustomer, 
            () => setState(() => _isExpandedCustomer = !_isExpandedCustomer)),
          if (_isExpandedCustomer)
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Column(
                children: [
                  if (customers.isNotEmpty) ...[
                    DropdownButtonFormField<Customer>(
                      value: _selectedCustomer,
                      hint: Text('Select existing customer'),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: SaaSTheme.spaceMd,
                          vertical: SaaSTheme.spaceSm,
                        ),
                      ),
                      items: customers.map((customer) {
                        return DropdownMenuItem<Customer>(
                          value: customer,
                          child: Text(customer.name),
                        );
                      }).toList(),
                      onChanged: (customer) {
                        setState(() {
                          _selectedCustomer = customer;
                          if (customer != null) {
                            _customerNameController.text = customer.name;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: SaaSTheme.spaceSm),
                    Row(
                      children: [
                        Expanded(child: Divider(color: SaaSTheme.border)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: SaaSTheme.spaceSm),
                          child: Text('OR', style: SaaSTheme.caption),
                        ),
                        Expanded(child: Divider(color: SaaSTheme.border)),
                      ],
                    ),
                    const SizedBox(height: SaaSTheme.spaceSm),
                  ],
                  SaaSInputField(
                    controller: _customerNameController,
                    hint: 'Enter customer name',
                    prefixIcon: const Icon(Icons.person_outline),
                    label: 'Customer Name',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                    onChanged: (_) => setState(() => _selectedCustomer = null),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTravelDetailsSection() {
    return Container(
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        children: [
          _buildSectionHeader('Travel Details', Icons.flight, _isExpandedTravel, 
            () => setState(() => _isExpandedTravel = !_isExpandedTravel)),
          if (_isExpandedTravel)
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateSelector(),
                      ),
                      const SizedBox(width: SaaSTheme.spaceMd),
                      Expanded(
                        child: _buildTimeSelector(),
                      ),
                    ],
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  SaaSInputField(
                    controller: _fromStationController,
                    hint: 'From station',
                    prefixIcon: const Icon(Icons.trip_origin, color: SaaSTheme.error),
                    label: 'From Station',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  SaaSInputField(
                    controller: _toStationController,
                    hint: 'To station',
                    prefixIcon: const Icon(Icons.location_on, color: SaaSTheme.success),
                    label: 'To Station',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  _buildTicketTypeSelector(),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  SaaSInputField(
                    controller: _pnrController,
                    hint: '10-digit PNR (optional)',
                    prefixIcon: const Icon(Icons.confirmation_number),
                    label: 'PNR Number',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  _buildWalletSelector(),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime.now().subtract(const Duration(days: 30)),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (date != null) {
          setState(() => _selectedDate = date);
        }
      },
      borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          border: Border.all(color: SaaSTheme.border),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 20, color: SaaSTheme.textSecondary),
            const SizedBox(width: SaaSTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Travel Date', style: SaaSTheme.caption),
                  Text(
                    DateFormat('dd MMM').format(_selectedDate),
                    style: SaaSTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSelector() {
    return InkWell(
      onTap: () async {
        final time = await showTimePicker(
          context: context,
          initialTime: _selectedTime,
        );
        if (time != null) {
          setState(() => _selectedTime = time);
        }
      },
      borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          border: Border.all(color: SaaSTheme.border),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time, size: 20, color: SaaSTheme.textSecondary),
            const SizedBox(width: SaaSTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Time', style: SaaSTheme.caption),
                  Text(
                    _selectedTime.format(context),
                    style: SaaSTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketTypeSelector() {
    final ticketTypes = [
      (TicketType.sleeper, 'Sleeper', Icons.bed),
      (TicketType.ac3Tier, 'AC3', Icons.airline_seat_recline_normal),
      (TicketType.ac2Tier, 'AC2', Icons.airline_seat_recline_extra),
      (TicketType.ac1Tier, 'AC1', Icons.airline_seat_flat),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ticket Type', style: SaaSTheme.caption),
        const SizedBox(height: SaaSTheme.spaceXs),
        Wrap(
          spacing: SaaSTheme.spaceSm,
          children: ticketTypes.map((type) {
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
                      ? SaaSTheme.primary.withValues(alpha: 0.15)
                      : SaaSTheme.surface,
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusFull),
                  border: Border.all(
                    color: isSelected ? SaaSTheme.primary : SaaSTheme.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(type.$3, size: 16, color: isSelected ? SaaSTheme.primary : SaaSTheme.textSecondary),
                    const SizedBox(width: 4),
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

  Widget _buildWalletSelector() {
    final provider = context.watch<AppProvider>();
    final bookingIds = provider.bookingIds;

    return DropdownButtonFormField<BookingId>(
      value: _selectedBookingId,
      hint: const Text('Select Wallet'),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.account_balance_wallet),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
      ),
      items: bookingIds.map((bookingId) {
        return DropdownMenuItem<BookingId>(
          value: bookingId,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(bookingId.name),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: bookingId.isLowBalance
                      ? SaaSTheme.warning.withValues(alpha: 0.2)
                      : SaaSTheme.success.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '₹${bookingId.balance.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: bookingId.isLowBalance ? SaaSTheme.warning : SaaSTheme.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) => setState(() => _selectedBookingId = value),
      validator: (value) {
        if (value == null) return 'Please select a wallet';
        return null;
      },
    );
  }

  Widget _buildPricingSection() {
    final isProfit = _profit >= 0;
    final profitColor = isProfit ? SaaSTheme.success : SaaSTheme.error;
    
    return Container(
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        children: [
          _buildSectionHeader('Pricing', Icons.currency_rupee, _isExpandedPricing, 
            () => setState(() => _isExpandedPricing = !_isExpandedPricing)),
          if (_isExpandedPricing)
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cost Price', style: SaaSTheme.caption),
                            const SizedBox(height: SaaSTheme.spaceXs),
                            TextFormField(
                              controller: _costPriceController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                              ],
                              style: SaaSTheme.numberMedium,
                              decoration: InputDecoration(
                                prefixText: '₹ ',
                                hintText: '0',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                final amount = double.tryParse(value);
                                if (amount == null || amount <= 0) {
                                  return 'Invalid';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SaaSTheme.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Selling Price', style: SaaSTheme.caption),
                            const SizedBox(height: SaaSTheme.spaceXs),
                            TextFormField(
                              controller: _sellingPriceController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                              ],
                              style: SaaSTheme.numberMedium,
                              decoration: InputDecoration(
                                prefixText: '₹ ',
                                hintText: '0',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                final amount = double.tryParse(value);
                                if (amount == null || amount <= 0) {
                                  return 'Invalid';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: _profit),
                    duration: const Duration(milliseconds: 300),
                    builder: (context, value, child) {
                      return Container(
                        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              profitColor.withValues(alpha: 0.1),
                              profitColor.withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                          border: Border.all(color: profitColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              value >= 0 ? Icons.trending_up : Icons.trending_down,
                              color: profitColor,
                              size: 24,
                            ),
                            const SizedBox(width: SaaSTheme.spaceSm),
                            Column(
                              children: [
                                Text(
                                  value >= 0 ? 'Profit' : 'Loss',
                                  style: SaaSTheme.caption.copyWith(color: profitColor),
                                ),
                                Text(
                                  '${value >= 0 ? '+' : '-'}₹${value.abs().toStringAsFixed(0)}',
                                  style: SaaSTheme.numberLarge.copyWith(color: profitColor),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExtraDetailsSection() {
    return Container(
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        children: [
          _buildSectionHeader('Extra Details', Icons.more_horiz, _isExpandedExtra, 
            () => setState(() => _isExpandedExtra = !_isExpandedExtra)),
          if (_isExpandedExtra)
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Column(
                children: [
                  DropdownButtonFormField<IrctcStatus>(
                    value: _selectedIrctcStatus,
                    decoration: InputDecoration(
                      labelText: 'IRCTC Status',
                      prefixIcon: const Icon(Icons.check_circle_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                      ),
                    ),
                    items: IrctcStatus.values.map((status) {
                      return DropdownMenuItem<IrctcStatus>(
                        value: status,
                        child: Text(status.displayName),
                      );
                    }).toList(),
                    onChanged: (status) {
                      if (status != null) {
                        setState(() => _selectedIrctcStatus = status);
                      }
                    },
                  ),
                  const SizedBox(height: SaaSTheme.spaceMd),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    style: SaaSTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'Additional notes (optional)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SaaSButton(
      label: 'Add Ticket',
      onPressed: _isValid ? _submit : null,
      isLoading: _isLoading,
      isExpanded: true,
      variant: ButtonVariant.primary,
      icon: Icons.confirmation_number,
    );
  }
}