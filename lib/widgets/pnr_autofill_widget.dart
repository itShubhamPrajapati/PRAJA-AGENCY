import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../services/pnr_service.dart';
import '../models/pnr_model.dart';

class PnrAutoFillField extends StatefulWidget {
  final TextEditingController controller;
  final Function(Map<String, dynamic>) onAutoFill;
  final String? hintText;
  final String? labelText;
  final String? errorText;

  const PnrAutoFillField({
    super.key,
    required this.controller,
    required this.onAutoFill,
    this.hintText,
    this.labelText,
    this.errorText,
  });

  @override
  State<PnrAutoFillField> createState() => _PnrAutoFillFieldState();
}

class _PnrAutoFillFieldState extends State<PnrAutoFillField> {
  final PnrController _pnrController = PnrController();
  String? _errorMessage;
  bool _showSuccess = false;

  @override
  void dispose() {
    _pnrController.dispose();
    super.dispose();
  }

  void _handlePnrChange(String value) {
    // Clear error when user types
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }

    // Clear success indicator when PNR changes
    if (_showSuccess && value.length < 10) {
      setState(() => _showSuccess = false);
    }

    // Trigger debounced API call
    _pnrController.onPnrChanged(value);
  }

  Future<void> _handleFetch() async {
    if (widget.controller.text.length == 10) {
      await _pnrController.fetchPnr(widget.controller.text);
    }
  }

  void _handleAutoFill() {
    if (_pnrController.lastPnr != null && _pnrController.lastPnr!.isValid) {
      final data = _pnrController.getFormData();
      widget.onAutoFill(data);
      
      setState(() => _showSuccess = true);
      
      // Hide success indicator after 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() => _showSuccess = false);
        }
      });
    }
  }

  String? _getErrorMessage() {
    if (_errorMessage != null) return _errorMessage;
    if (widget.errorText != null) return widget.errorText;
    
    if (_pnrController.lastError != null) {
      return _pnrController.lastError!.message;
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _pnrController,
      builder: (context, _) {
        // Auto-fill when data is ready
        if (_pnrController.lastPnr != null && 
            _pnrController.lastPnr!.isValid && 
            _pnrController.isLoading == false) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _handleAutoFill();
          });
        }

        return TextField(
          controller: widget.controller,
          onChanged: _handlePnrChange,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: InputDecoration(
            labelText: widget.labelText ?? 'PNR Number',
            hintText: widget.hintText ?? 'Enter 10-digit PNR',
            errorText: _getErrorMessage(),
            prefixIcon: const Icon(Icons.confirmation_number_outlined),
            suffixIcon: _buildSuffixIcon(),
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
        );
      },
    );
  }

  Widget _buildSuffixIcon() {
    if (_pnrController.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
          ),
        ),
      );
    }

    if (_showSuccess) {
      return Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.2),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check,
          color: Color(0xFF10B981),
          size: 18,
        ),
      );
    }

    if (widget.controller.text.length == 10 && !_pnrController.isLoading) {
      return IconButton(
        icon: const Icon(Icons.search, color: Color(0xFF6366F1)),
        onPressed: _handleFetch,
        tooltip: 'Fetch PNR details',
      );
    }

    return const SizedBox.shrink();
  }
}

/// Standalone PNR Status Widget for displaying PNR details
/// Can be used in forms or as a separate widget
class PnrStatusCard extends StatelessWidget {
  final PnrController controller;
  final VoidCallback? onClear;

  const PnrStatusCard({
    super.key,
    required this.controller,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isLoading) {
          return _buildLoadingCard();
        }

        if (controller.lastError != null) {
          return _buildErrorCard(controller.lastError!);
        }

        if (controller.lastPnr != null) {
          return _buildSuccessCard(controller.lastPnr!);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF6366F1).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Fetching PNR details...',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(PnrServiceException error) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFEF4444).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: Color(0xFFEF4444),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              error.message,
              style: const TextStyle(
                color: Color(0xFFEF4444),
              ),
            ),
          ),
          if (onClear != null)
            IconButton(
              icon: const Icon(Icons.close, color: Color(0xFFEF4444)),
              onPressed: onClear,
            ),
        ],
      ),
    );
  }

  Widget _buildSuccessCard(PnrModel pnr) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF10B981),
              ),
              const SizedBox(width: 8),
              const Text(
                'PNR Details Found',
                style: TextStyle(
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (onClear != null)
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF10B981)),
                  onPressed: onClear,
                ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow('From', pnr.sourceStation ?? 'N/A'),
          _buildInfoRow('To', pnr.destinationStation ?? 'N/A'),
          _buildInfoRow('Journey', pnr.formattedDate),
          if (pnr.trainName != null)
            _buildInfoRow('Train', '${pnr.trainName} (${pnr.trainNumber})'),
          if (pnr.passengerCount > 0)
            _buildInfoRow('Passengers', '${pnr.passengerCount}'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Example usage widget showing how to integrate PNR auto-fill
class PnrAutoFillExample extends StatefulWidget {
  const PnrAutoFillExample({super.key});

  @override
  State<PnrAutoFillExample> createState() => _PnrAutoFillExampleState();
}

class _PnrAutoFillExampleState extends State<PnrAutoFillExample> {
  final _pnrController = TextEditingController();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _dateController = TextEditingController();

  void _handleAutoFill(Map<String, dynamic> data) {
    // Only update if widget is mounted
    if (!mounted) return;

    setState(() {
      if (data['source'] != null) {
        _fromController.text = data['source'];
      }
      if (data['destination'] != null) {
        _toController.text = data['destination'];
      }
      if (data['journeyDate'] != null) {
        _dateController.text = DateFormat('dd-MM-yyyy').format(data['journeyDate']);
      }
    });

    // Show success snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('PNR details auto-filled successfully'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  void dispose() {
    _pnrController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: const Text('Add Ticket'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PNR Field with Auto-fill
            PnrAutoFillField(
              controller: _pnrController,
              onAutoFill: _handleAutoFill,
              labelText: 'PNR Number',
              hintText: 'Enter 10-digit PNR number',
            ),
            const SizedBox(height: 20),
            
            // Manual fields (can be auto-filled)
            TextField(
              controller: _fromController,
              decoration: InputDecoration(
                labelText: 'From Station',
                prefixIcon: const Icon(Icons.train),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: const Color(0xFF1E1E2A),
              ),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _toController,
              decoration: InputDecoration(
                labelText: 'To Station',
                prefixIcon: const Icon(Icons.train),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: const Color(0xFF1E1E2A),
              ),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _dateController,
              decoration: InputDecoration(
                labelText: 'Journey Date',
                prefixIcon: const Icon(Icons.calendar_today),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: const Color(0xFF1E1E2A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}