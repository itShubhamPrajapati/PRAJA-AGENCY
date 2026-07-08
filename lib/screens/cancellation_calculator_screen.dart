import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../widgets/glass_text_field.dart';

class CancellationCalculatorScreen extends StatefulWidget {
  const CancellationCalculatorScreen({super.key});

  @override
  State<CancellationCalculatorScreen> createState() => _CancellationCalculatorScreenState();
}

class _CancellationCalculatorScreenState extends State<CancellationCalculatorScreen> {
  final TextEditingController _priceController = TextEditingController();
  
  DateTime? _departureTime;
  DateTime? _cancellationTime = DateTime.now();
  
  String _selectedClass = 'Sleeper (SL)';
  final List<String> _ticketClasses = [
    'First AC (1AC)',
    'Second AC (2AC)',
    'Third AC / Chair Car (3AC/CC)',
    'Sleeper (SL)',
    'Second Seating (2S)'
  ];

  double? _calculatedRefund;
  double? _calculatedDeduction;

  void _calculateRefund() {
    FocusScope.of(context).unfocus();
    final priceStr = _priceController.text;
    if (priceStr.isEmpty || _departureTime == null || _cancellationTime == null) {
      _showError('Please enter ticket price and both dates.');
      return;
    }

    final price = double.tryParse(priceStr);
    if (price == null || price <= 0) {
      _showError('Please enter a valid ticket price.');
      return;
    }

    if (_cancellationTime!.isAfter(_departureTime!)) {
      _showError('Cancellation time cannot be after departure time.');
      return;
    }

    final duration = _departureTime!.difference(_cancellationTime!);
    final hoursLeft = duration.inHours;

    // Base minimum flat cancellation charges per passenger per IRCTC rules
    double minCharge = 60.0;
    if (_selectedClass.contains('1AC')) minCharge = 240.0;
    if (_selectedClass.contains('2AC')) minCharge = 200.0;
    if (_selectedClass.contains('3AC')) minCharge = 180.0;
    if (_selectedClass.contains('Sleeper')) minCharge = 120.0;

    double deduction = 0.0;

    if (hoursLeft > 48) {
      // More than 48 hours before departure
      deduction = minCharge;
    } else if (hoursLeft > 12 && hoursLeft <= 48) {
      // Between 48 hours and 12 hours before scheduled departure
      deduction = (price * 0.25).clamp(minCharge, double.infinity);
    } else if (hoursLeft > 4 && hoursLeft <= 12) {
      // Between 12 hours and 4 hours before chart preparation
      deduction = (price * 0.50).clamp(minCharge, double.infinity);
    } else {
      // Less than 4 hours - usually no refund for confirmed tickets
      deduction = price; 
    }

    setState(() {
      _calculatedDeduction = deduction;
      _calculatedRefund = (price - deduction).clamp(0.0, double.infinity);
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor)
    );
  }

  Future<void> _pickDateTime(bool isDeparture) async {
    final initialDate = isDeparture 
        ? (_departureTime ?? DateTime.now().add(const Duration(days: 1))) 
        : (_cancellationTime ?? DateTime.now());

    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;

    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (time == null) return;

    setState(() {
      final selected = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      if (isDeparture) {
        _departureTime = selected;
      } else {
        _cancellationTime = selected;
      }
    });
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Select Date & Time';
    return '${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year} '
           '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cancellation Calculator'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Estimate authentic IRCTC standardized refunds before cancelling your client\'s PNR.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            GlassTextField(
              controller: _priceController,
              labelText: 'Original Ticket Price (₹)',
              prefixIcon: Icons.currency_rupee,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            GlassDropdownField<String>(
              value: _selectedClass,
              labelText: 'Ticket Class Category',
              prefixIcon: Icons.train,
              items: _ticketClasses.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedClass = val);
              },
            ),
            const SizedBox(height: 16),
            _buildDateTimePicker(
              label: 'Departure Time',
              icon: Icons.flight_takeoff,
              value: _formatDate(_departureTime),
              onTap: () => _pickDateTime(true),
            ),
            const SizedBox(height: 16),
            _buildDateTimePicker(
              label: 'Cancellation Time',
              icon: Icons.cancel_outlined,
              value: _formatDate(_cancellationTime),
              onTap: () => _pickDateTime(false),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _calculateRefund,
              child: const Text('Calculate Refund', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
            ),
            const SizedBox(height: 32),

            // Animated Results output
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(opacity: animation, child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(animation),
                  child: child,
                ));
              },
              child: _calculatedRefund != null 
                  ? _buildResultCard()
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimePicker({
    required String label, 
    required String value, 
    required IconData icon, 
    required VoidCallback onTap
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1F2A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade800, width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 20),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(color: Colors.white, fontSize: 16)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Container(
      key: ValueKey<double>(_calculatedRefund!),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.darkCard, AppTheme.darkBackground],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 2,
          )
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline, color: AppTheme.successColor, size: 48),
          const SizedBox(height: 16),
          const Text('Customer Refund Amount', style: TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            '₹${_calculatedRefund?.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: AppTheme.successColor,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Deduction Penalty', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(
                    '₹${_calculatedDeduction?.toStringAsFixed(2)}',
                    style: TextStyle(color: AppTheme.errorColor, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Ticket Price', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(
                    '₹${_priceController.text}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              )
            ],
          )
        ],
      ),
    );
  }
}
