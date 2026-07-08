import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/wallet_service.dart';
import '../services/services.dart';
import '../services/ocr_service.dart';
import '../utils/app_theme.dart';
import '../utils/haptic_util.dart';
import '../widgets/station_autocomplete.dart';

/// Add Ticket screen for creating new tickets
class AddTicketScreen extends StatefulWidget {
  const AddTicketScreen({super.key});

  @override
  State<AddTicketScreen> createState() => _AddTicketScreenState();
}

class _AddTicketScreenState extends State<AddTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Form controllers
  final _customerNameController = TextEditingController();
  final _fromStationController = TextEditingController();
  final _toStationController = TextEditingController();
  final _pnrController = TextEditingController();
  final _ticketPriceController = TextEditingController();
  final _amountReceivedController = TextEditingController();
  final _notesController = TextEditingController();

  // Auto-calculated values (for display only)
  double _displayPending = 0;
  double _displayProfit = 0;
  bool _isFullyPaid = false;

  // Calculate total price from ticket price field
  double get _totalPrice {
    final ticketPrice = double.tryParse(_ticketPriceController.text) ?? 0;
    return ticketPrice;
  }

  // Safe calculation function - no circular updates
  void _calculatePendingAndProfit() {
    if (!mounted) return;
    final totalPrice = _totalPrice;
    final amountReceived = double.tryParse(_amountReceivedController.text) ?? 0;
    
    setState(() {
      if (amountReceived >= _totalPrice) {
        _displayPending = 0;
        _displayProfit = amountReceived - _totalPrice;
        _isFullyPaid = _displayProfit == 0;
      } else {
        _displayPending = _totalPrice - amountReceived;
        _displayProfit = 0;
        _isFullyPaid = false;
      }
    });
  }

  // Selected values
  Customer? _selectedCustomer;
  BookingId? _selectedBookingId;
  TicketType _selectedTicketType = TicketType.sleeper;
  IrctcStatus _selectedIrctcStatus = IrctcStatus.cnf; // Default to CNF (most common)
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  // Quick add mode
  bool _isQuickAdd = false;

  // Passengers list
  List<Passenger> _passengers = [];
  
  // OCR scanning state
  bool _isScanning = false;

  @override
  void dispose() {
    _customerNameController.dispose();
    _fromStationController.dispose();
    _toStationController.dispose();
    _pnrController.dispose();
    _ticketPriceController.dispose();
    _amountReceivedController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Scan ticket using OCR
  Future<void> _scanTicket() async {
    setState(() => _isScanning = true);
    
    try {
      final result = await OcrService.instance.scanTicket();
      
      if (!mounted) return;
      
      if (result.success && result.pnrNumber != null) {
        // Auto-fill form fields with scanned data
        setState(() {
          if (result.pnrNumber != null) {
            _pnrController.text = result.pnrNumber!;
          }
          if (result.passengerName != null) {
            _customerNameController.text = result.passengerName!;
          }
          if (result.fromStation != null) {
            _fromStationController.text = result.fromStation!;
          }
          if (result.toStation != null) {
            _toStationController.text = result.toStation!;
          }
          if (result.travelDate != null) {
            _selectedDate = result.travelDate!;
          }
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ticket scanned successfully! Please verify the details.'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.errorMessage ?? 'Could not parse ticket. Please enter details manually.'),
            backgroundColor: AppTheme.warningColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error scanning ticket: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }
  }

  // Show dialog to add a passenger
  void _showAddPassengerDialog({int? index}) {
    final isEditing = index != null;
    final passenger = isEditing ? _passengers[index] : null;
    
    final nameController = TextEditingController(text: passenger?.name ?? '');
    final ageController = TextEditingController(
      text: passenger?.age.toString() ?? '',
    );
    Gender selectedGender = passenger?.gender ?? Gender.male;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Edit Passenger' : 'Add Passenger'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: ageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Age',
                    prefixIcon: Icon(Icons.cake),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Gender>(
                  value: selectedGender,
                  decoration: const InputDecoration(
                    labelText: 'Gender',
                    prefixIcon: Icon(Icons.wc),
                  ),
                  items: Gender.values.map((gender) {
                    return DropdownMenuItem(
                      value: gender,
                      child: Text(gender.displayName),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        selectedGender = value;
                      });
                    }
                  },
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
              onPressed: () {
                final name = nameController.text.trim();
                final age = int.tryParse(ageController.text.trim()) ?? 0;
                
                if (name.isEmpty || age <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter valid name and age'),
                    ),
                  );
                  return;
                }
                
                setState(() {
                  if (isEditing) {
                    _passengers[index] = Passenger(
                      id: _passengers[index].id,
                      name: name,
                      age: age,
                      gender: selectedGender,
                    );
                  } else {
                    _passengers.add(Passenger(
                      name: name,
                      age: age,
                      gender: selectedGender,
                    ));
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

  // Show quick add passengers dialog
  void _showQuickAddPassengersDialog() {
    final countController = TextEditingController(text: '1');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Add Passengers'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add multiple passengers at once'),
            const SizedBox(height: 16),
            TextField(
              controller: countController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Number of Passengers',
                prefixIcon: Icon(Icons.group_add),
              ),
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
              final count = int.tryParse(countController.text.trim()) ?? 0;
              if (count <= 0 || count > 10) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a valid number (1-10)'),
                  ),
                );
                return;
              }
              
              setState(() {
                for (int i = 0; i < count; i++) {
                  _passengers.add(Passenger(
                    name: 'Passenger ${_passengers.length + 1}',
                    age: 25,
                    gender: Gender.male,
                  ));
                }
              });
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // Delete a passenger
  void _deletePassenger(int index) {
    setState(() {
      _passengers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final customers = provider.customers;
    // Use all booking IDs, not just active ones
    final bookingIds = provider.bookingIds;
    debugPrint('Add Ticket: Loading ${bookingIds.length} booking IDs');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Ticket'),
        actions: [
          // Scan Ticket (OCR)
          _isScanning
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.document_scanner),
                  tooltip: 'Scan Ticket (OCR)',
                  onPressed: _scanTicket,
                ),
          // Quick add toggle
          TextButton.icon(
            onPressed: () {
              setState(() {
                _isQuickAdd = !_isQuickAdd;
              });
            },
            icon: Icon(
              _isQuickAdd ? Icons.list : Icons.flash_on,
              size: 20,
            ),
            label: Text(_isQuickAdd ? 'Full Form' : 'Quick Add'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Customer Details Card
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Customer Details'),
                    const SizedBox(height: 16),
                    if (_isQuickAdd)
                      _buildQuickAddFields()
                    else
                      _buildFullFormFields(customers, bookingIds),
                  ],
                ),
              ),
            ),
            
            // Travel Details Card
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Travel Details'),
                    const SizedBox(height: 16),
                    _buildDatePicker(context),
                    const SizedBox(height: 16),
                    _buildTimePicker(context),
                    const SizedBox(height: 16),
                    _buildStationFields(),
                  ],
                ),
              ),
            ),
            
            // Ticket Details Card
            Card(
              margin: const EdgeInsets.only(bottom: 24),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Ticket & Fare Details'),
                    const SizedBox(height: 16),
                    _buildBookingIdDropdown(bookingIds),
                    const SizedBox(height: 16),
                    _buildTicketTypeDropdown(),
                    const SizedBox(height: 16),
                    _buildIrctcStatusDropdown(),
                    const SizedBox(height: 16),
                    _buildPnrField(),
                    const SizedBox(height: 16),
                    _buildNotesField(),
                  ],
                ),
              ),
            ),
            
            // Passengers section
            _buildPassengersSection(),
            const SizedBox(height: 32),
            
            // Submit button
            _buildSubmitButton(provider),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
    );
  }

  Widget _buildQuickAddFields() {
    return Column(
      children: [
        // Customer name
        TextFormField(
          controller: _customerNameController,
          decoration: const InputDecoration(
            labelText: 'Customer Name',
            prefixIcon: Icon(Icons.person),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter customer name';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        
        // Quick amount - Ticket Price field
        TextFormField(
          controller: _ticketPriceController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Ticket Price',
            prefixIcon: Icon(Icons.currency_rupee),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Enter ticket price';
            }
            final amount = double.tryParse(value);
            if (amount == null) {
              return 'Invalid amount';
            }
            if (amount <= 0) {
              return 'Price must be greater than 0';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildFullFormFields(List<Customer> customers, List<BookingId> bookingIds) {
    return Column(
      children: [
        // Customer dropdown
        DropdownButtonFormField<Customer>(
          value: _selectedCustomer,
          decoration: const InputDecoration(
            labelText: 'Select Customer',
            prefixIcon: Icon(Icons.person),
          ),
          items: customers.map((customer) {
            return DropdownMenuItem(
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
          validator: (value) {
            if (value == null) {
              return 'Please select a customer';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        
        // Ticket Price and Amount Received row
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _ticketPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Ticket Price',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                onChanged: (_) => _calculatePendingAndProfit(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter ticket price';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Invalid amount';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _amountReceivedController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount Received',
                  prefixIcon: Icon(Icons.payments),
                ),
                onChanged: (_) => _calculatePendingAndProfit(),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final amount = double.tryParse(value);
                    if (amount == null) {
                      return 'Invalid amount';
                    }
                    if (amount < 0) {
                      return 'Amount cannot be negative';
                    }
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Auto-calculated Pending/Profit display
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _isFullyPaid 
                ? AppTheme.successColor.withValues(alpha: 0.1)
                : (_displayProfit > 0 
                    ? AppTheme.profitColor.withValues(alpha: 0.1)
                    : AppTheme.warningColor.withValues(alpha: 0.1)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _isFullyPaid 
                  ? AppTheme.successColor
                  : (_displayProfit > 0 
                      ? AppTheme.profitColor 
                      : AppTheme.warningColor),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isFullyPaid 
                    ? Icons.check_circle 
                    : (_displayProfit > 0 ? Icons.trending_up : Icons.pending),
                color: _isFullyPaid 
                    ? AppTheme.successColor
                    : (_displayProfit > 0 
                        ? AppTheme.profitColor 
                        : AppTheme.warningColor),
              ),
              const SizedBox(width: 8),
              Text(
                _isFullyPaid 
                    ? 'Fully Paid'
                    : (_displayProfit > 0 
                        ? 'Profit: ₹${_displayProfit.toStringAsFixed(0)}'
                        : 'Pending: ₹${_displayPending.toStringAsFixed(0)}'),
                style: TextStyle(
                  color: _isFullyPaid 
                      ? AppTheme.successColor
                      : (_displayProfit > 0 
                          ? AppTheme.profitColor 
                          : AppTheme.warningColor),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        
        // PNR Number (optional)
        TextFormField(
          controller: _pnrController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: const InputDecoration(
            labelText: 'PNR Number (Optional)',
            prefixIcon: Icon(Icons.confirmation_number),
            hintText: 'Enter 10 digit PNR',
          ),
          validator: (value) {
            if (value != null && value.isNotEmpty) {
              // PNR should be exactly 10 digits
              if (value.length != 10) {
                return 'PNR must be exactly 10 digits';
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDatePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime.now().subtract(const Duration(days: 30)),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (date != null) {
          setState(() {
            _selectedDate = date;
          });
        }
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Travel Date',
          prefixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
          DateFormat('dd MMMM yyyy').format(_selectedDate),
        ),
      ),
    );
  }

  Widget _buildTimePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final time = await showTimePicker(
          context: context,
          initialTime: _selectedTime,
        );
        if (time != null) {
          setState(() {
            _selectedTime = time;
          });
        }
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Travel Time',
          prefixIcon: Icon(Icons.access_time),
        ),
        child: Text(
          _selectedTime.format(context),
        ),
      ),
    );
  }

  Widget _buildStationFields() {
    return Column(
      children: [
        StationAutocomplete(
          label: 'From Station',
          initialValue: _fromStationController.text,
          icon: Icons.trip_origin,
          onSelected: (value) {
            _fromStationController.text = value;
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Enter station';
            }
            return null;
          },
        ),
        const SizedBox(height: 8),
        StationAutocomplete(
          label: 'To Station',
          initialValue: _toStationController.text,
          icon: Icons.location_on,
          onSelected: (value) {
            _toStationController.text = value;
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Enter station';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBookingIdDropdown(List<BookingId> bookingIds) {
    debugPrint('_buildBookingIdDropdown called with ${bookingIds.length} IDs');
    if (bookingIds.isEmpty) {
      return Card(
        color: AppTheme.warningColor.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.warning, color: AppTheme.warningColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No booking IDs found. Please create one in the Wallet tab first.',
                  style: TextStyle(color: AppTheme.warningColor),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DropdownButtonFormField<BookingId>(
      value: _selectedBookingId,
      decoration: const InputDecoration(
        labelText: 'Select Wallet',
        prefixIcon: Icon(Icons.account_balance_wallet),
      ),
      items: bookingIds.map((bookingId) {
        return DropdownMenuItem<BookingId>(
          value: bookingId,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(bookingId.name),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: bookingId.isLowBalance 
                      ? AppTheme.warningColor.withValues(alpha: 0.2)
                      : AppTheme.successColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '₹${bookingId.balance.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: bookingId.isLowBalance ? AppTheme.warningColor : AppTheme.successColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (bookingId) {
        setState(() {
          _selectedBookingId = bookingId;
        });
        // Check balance when selected
        if (bookingId != null && bookingId.isLowBalance) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Low balance warning: ₹${bookingId.balance.toStringAsFixed(0)}'),
              backgroundColor: AppTheme.warningColor,
            ),
          );
        }
      },
      validator: (value) {
        if (value == null) {
          return 'Please select a booking ID';
        }
        return null;
      },
    );
  }

  Widget _buildTicketTypeDropdown() {
    return DropdownButtonFormField<TicketType>(
      value: _selectedTicketType,
      decoration: const InputDecoration(
        labelText: 'Ticket Type',
        prefixIcon: Icon(Icons.airline_seat_recline_normal),
      ),
      items: TicketType.values.map((type) {
        return DropdownMenuItem(
          value: type,
          child: Text(type.displayName),
        );
      }).toList(),
      onChanged: (type) {
        if (type != null) {
          setState(() {
            _selectedTicketType = type;
          });
        }
      },
    );
  }

  Widget _buildIrctcStatusDropdown() {
    return DropdownButtonFormField<IrctcStatus>(
      value: _selectedIrctcStatus,
      decoration: const InputDecoration(
        labelText: 'IRCTC Status',
        prefixIcon: Icon(Icons.check_circle_outline),
      ),
      items: IrctcStatus.values.map((status) {
        return DropdownMenuItem(
          value: status,
          child: Text(status.displayName),
        );
      }).toList(),
      onChanged: (status) {
        if (status != null) {
          setState(() {
            _selectedIrctcStatus = status;
          });
        }
      },
    );
  }

  Widget _buildPnrField() {
    return TextFormField(
      controller: _pnrController,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'PNR Number (Optional)',
        prefixIcon: Icon(Icons.confirmation_number),
      ),
      validator: (value) {
        if (value != null && value.isNotEmpty) {
          final cleanPnr = value.replaceAll(RegExp(r'\D'), '');
          if (cleanPnr.length != 10) {
            return 'PNR must be exactly 10 digits';
          }
        }
        return null;
      },
    );
  }

  Widget _buildAmountField() {
    // For simple mode - single ticket price field
    return TextFormField(
      controller: _ticketPriceController,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Ticket Price',
        prefixIcon: Icon(Icons.currency_rupee),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter ticket price';
        }
        final amount = double.tryParse(value);
        if (amount == null) {
          return 'Please enter a valid amount';
        }
        if (amount <= 0) {
          return 'Price must be greater than 0';
        }
        return null;
      },
    );
  }

  Widget _buildNotesField() {
    return TextFormField(
      controller: _notesController,
      maxLines: 3,
      decoration: const InputDecoration(
        labelText: 'Notes (Optional)',
        prefixIcon: Icon(Icons.note),
        alignLabelWithHint: true,
      ),
    );
  }

  Widget _buildPassengersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section title with count
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle('Passengers'),
            if (_passengers.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_passengers.length} ${_passengers.length == 1 ? 'Passenger' : 'Passengers'}',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        
        // Add passenger buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showAddPassengerDialog(),
                icon: const Icon(Icons.person_add),
                label: const Text('Add Passenger'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _showQuickAddPassengersDialog,
              icon: const Icon(Icons.group_add),
              label: const Text('Quick Add'),
            ),
          ],
        ),
        
        // Passengers list
        if (_passengers.isNotEmpty) ...[
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _passengers.length,
            itemBuilder: (context, index) {
              final passenger = _passengers[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(passenger.name),
                  subtitle: Text(
                    'Age: ${passenger.age} | ${passenger.gender.displayName}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 20),
                        onPressed: () => _showAddPassengerDialog(index: index),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                        onPressed: () => _deletePassenger(index),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton(AppProvider provider) {
    return ElevatedButton(
      onPressed: provider.isLoading ? null : () => _submitTicket(provider),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: provider.isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Add Ticket'),
      ),
    );
  }

  Future<void> _submitTicket(AppProvider provider) async {
    if (!_formKey.currentState!.validate()) return;

    // Check wallet balance before booking
    if (_selectedBookingId != null && _totalPrice > 0) {
      if (_selectedBookingId!.balance < _totalPrice) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Insufficient balance! Available: ₹${_selectedBookingId!.balance.toStringAsFixed(2)}, Required: ₹${_totalPrice.toStringAsFixed(2)}'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
        return;
      }
    }

    // Show loading
    setState(() {});

    try {
      // Create customer if not selected
      String customerId;
      String customerName;

      if (_selectedCustomer != null) {
        customerId = _selectedCustomer!.id;
        customerName = _selectedCustomer!.name;
      } else {
        // Create new customer
        final newCustomer = Customer(
          name: _customerNameController.text.trim(),
          phoneNumber: '',
        );
        await provider.addCustomer(newCustomer);
        customerId = newCustomer.id;
        customerName = newCustomer.name;
      }

      // Format time
      final timeString =
          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

      // Create ticket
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
        totalAmount: _totalPrice,
        paidAmount: double.tryParse(_amountReceivedController.text) ?? 0,
        notes: _notesController.text.trim(),
        passengers: _passengers,
      );

      await provider.addTicket(ticket);

      // CRITICAL: Create wallet transaction for ticket booking
      if (_selectedBookingId != null && _totalPrice > 0) {
        // Create wallet transaction using WalletService
        await WalletService().deductMoney(
          bookingId: _selectedBookingId!.id,
          amount: _totalPrice,
          ticketId: ticket.id,
          description: 'Ticket booking - ${ticket.pnrNumber.isNotEmpty ? ticket.pnrNumber : "N/A"}',
          appProvider: provider,
        );
      }

      // Haptic feedback for success
      HapticUtil.medium();

      // Show success
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ticket added successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );

        // Clear form
        _clearForm();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _clearForm() {
    _customerNameController.clear();
    _fromStationController.clear();
    _toStationController.clear();
    _pnrController.clear();
    _ticketPriceController.clear();
    _amountReceivedController.clear();
    _notesController.clear();
    setState(() {
      _selectedCustomer = null;
      _selectedBookingId = null;
      _selectedDate = DateTime.now();
      _selectedTime = TimeOfDay.now();
      _selectedTicketType = TicketType.sleeper;
      _selectedIrctcStatus = IrctcStatus.cnf;
      _passengers = [];
    });
  }
}
