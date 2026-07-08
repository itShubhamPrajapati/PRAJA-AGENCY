import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../utils/saas_theme.dart';
import '../../utils/haptic_util.dart';
import '../../services/wallet_service.dart';
import '../../widgets/form_widgets.dart' hide ButtonVariant, LivePreviewBanner;
import '../../widgets/saas_inputs.dart';

export '../../widgets/form_widgets.dart' show AnimatedToggleRow;

enum TransactionType { credit, debit }

enum TransactionCategory { ticket, expense, refund, other }

class WalletEntryScreen extends StatefulWidget {
  final BookingId? preSelectedBookingId;
  final TransactionType? preSelectedType;
  
  const WalletEntryScreen({
    super.key,
    this.preSelectedBookingId,
    this.preSelectedType,
  });

  @override
  State<WalletEntryScreen> createState() => _WalletEntryScreenState();
}

class _WalletEntryScreenState extends State<WalletEntryScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final _customCategoryController = TextEditingController();
  
  late AnimationController _previewAnimationController;
  late Animation<double> _previewFadeAnimation;
  
  TransactionType _selectedType = TransactionType.credit;
  TransactionCategory _selectedCategory = TransactionCategory.other;
  DateTime _selectedDate = DateTime.now();
  
  BookingId? _selectedBookingId;
  bool _showCustomCategory = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.preSelectedType ?? TransactionType.credit;
    _selectedBookingId = widget.preSelectedBookingId;
    
    _previewAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _previewFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _previewAnimationController,
        curve: Curves.easeInOut,
      ),
    );
    _previewAnimationController.forward();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _customCategoryController.dispose();
    _previewAnimationController.dispose();
    super.dispose();
  }

  double get _amount => double.tryParse(_amountController.text) ?? 0;

  String get _previewMessage {
    if (_amount <= 0) return '';
    if (_selectedType == TransactionType.credit) {
      return 'This Credit entry will increase balance by ₹${_amount.toStringAsFixed(0)}';
    } else {
      return 'This Debit entry will decrease balance by ₹${_amount.toStringAsFixed(0)}';
    }
  }

  bool get _isValid {
    return _amount > 0 && _selectedBookingId != null;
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

    if (_amount <= 0) {
      showSaaSToast(context, 'Please enter a valid amount', ToastType.error);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final provider = context.read<AppProvider>();
      final amount = double.parse(_amountController.text);
      
      String categoryLabel;
      if (_selectedCategory == TransactionCategory.other && _customCategoryController.text.isNotEmpty) {
        categoryLabel = _customCategoryController.text.trim();
      } else {
        categoryLabel = _selectedCategory.name;
      }

      if (_selectedType == TransactionType.credit) {
        await WalletService().addMoney(
          bookingId: _selectedBookingId!.id,
          amount: amount,
          description: _notesController.text.trim().isEmpty 
              ? '$categoryLabel credit' 
              : _notesController.text.trim(),
          appProvider: provider,
        );
      } else {
        if (_selectedBookingId!.balance < amount) {
          if (mounted) {
            showSaaSToast(
              context, 
              'Insufficient balance! Available: ₹${_selectedBookingId!.balance.toStringAsFixed(0)}',
              ToastType.error,
            );
          }
          return;
        }
        
        await WalletService().deductMoney(
          bookingId: _selectedBookingId!.id,
          amount: amount,
          description: _notesController.text.trim().isEmpty 
              ? '$categoryLabel debit' 
              : _notesController.text.trim(),
          appProvider: provider,
        );
      }

      HapticUtil.medium();
      
      if (mounted) {
        showSaaSToast(
          context, 
          _selectedType == TransactionType.credit 
              ? '₹${amount.toStringAsFixed(0)} added to wallet' 
              : '₹${amount.toStringAsFixed(0)} debited from wallet',
          ToastType.success,
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        showSaaSToast(context, 'Failed to process. Check network.', ToastType.error);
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
    final bookingIds = provider.bookingIds;

    return Scaffold(
      backgroundColor: SaaSTheme.background,
      appBar: AppBar(
        backgroundColor: SaaSTheme.surface,
        elevation: 0,
        title: Text('Add Wallet Entry', style: SaaSTheme.headingSmall),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(SaaSTheme.spaceMd),
          children: [
            _buildLivePreviewBanner(),
            const SizedBox(height: SaaSTheme.spaceLg),
            _buildAmountSection(),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildWalletSelector(bookingIds),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildTypeSelector(),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildCategorySelector(),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildDateSelector(),
            const SizedBox(height: SaaSTheme.spaceMd),
            _buildNotesSection(),
            const SizedBox(height: SaaSTheme.spaceLg),
            _buildSubmitButton(),
            const SizedBox(height: SaaSTheme.spaceLg),
          ],
        ),
      ),
    );
  }

  Widget _buildLivePreviewBanner() {
    if (_amount <= 0) return const SizedBox.shrink();
    
    final isPositive = _selectedType == TransactionType.credit;
    final color = isPositive ? SaaSTheme.success : SaaSTheme.error;
    
    return FadeTransition(
      opacity: _previewFadeAnimation,
      child: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.1),
              color.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceSm),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
              ),
              child: Icon(
                isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(width: SaaSTheme.spaceMd),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _previewMessage,
                  key: ValueKey(_previewMessage),
                  style: SaaSTheme.bodyMedium.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountSection() {
    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceLg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: SaaSTheme.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ENTER AMOUNT',
            style: SaaSTheme.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '₹',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: SaaSTheme.spaceSm),
              Expanded(
                child: TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWalletSelector(List<BookingId> bookingIds) {
    return Container(
      margin: const EdgeInsets.only(bottom: SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(SaaSTheme.spaceMd),
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet, size: 20, color: SaaSTheme.primary),
                const SizedBox(width: SaaSTheme.spaceSm),
                Text(
                  'SELECT WALLET',
                  style: SaaSTheme.caption.copyWith(
                    color: SaaSTheme.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(SaaSTheme.spaceMd),
            child: bookingIds.isEmpty
                ? Text(
                    'No wallets available',
                    style: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.textTertiary),
                  )
                : DropdownButtonFormField<BookingId>(
                    value: _selectedBookingId,
                    hint: Text('Select a wallet'),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: SaaSTheme.spaceMd,
                        vertical: SaaSTheme.spaceSm,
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: SaaSTheme.spaceSm,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: bookingId.balance > 500
                                    ? SaaSTheme.success.withValues(alpha: 0.1)
                                    : SaaSTheme.warning.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
                              ),
                              child: Text(
                                '₹${bookingId.balance.toStringAsFixed(0)}',
                                style: SaaSTheme.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: bookingId.balance > 500
                                      ? SaaSTheme.success
                                      : SaaSTheme.warning,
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
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      margin: const EdgeInsets.only(bottom: SaaSTheme.spaceMd),
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.swap_vert, size: 20, color: SaaSTheme.primary),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(
                'TRANSACTION TYPE',
                style: SaaSTheme.caption.copyWith(
                  color: SaaSTheme.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          AnimatedToggleRow<TransactionType>(
            options: TransactionType.values,
            selectedOption: _selectedType,
            onOptionSelected: (type) => setState(() => _selectedType = type),
            labelBuilder: (type) => type == TransactionType.credit ? 'Credit' : 'Debit',
            iconBuilder: (type) => type == TransactionType.credit 
                ? Icons.arrow_upward 
                : Icons.arrow_downward,
            colorBuilder: (type) => type == TransactionType.credit 
                ? SaaSTheme.success 
                : SaaSTheme.error,
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    final categories = TransactionCategory.values;
    
    return Container(
      margin: const EdgeInsets.only(bottom: SaaSTheme.spaceMd),
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category, size: 20, color: SaaSTheme.primary),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(
                'CATEGORY',
                style: SaaSTheme.caption.copyWith(
                  color: SaaSTheme.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          Wrap(
            spacing: SaaSTheme.spaceSm,
            runSpacing: SaaSTheme.spaceSm,
            children: categories.map((category) {
              final isSelected = _selectedCategory == category;
              final label = category.name[0].toUpperCase() + category.name.substring(1);
              
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = category),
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
                      if (isSelected) ...[
                        Icon(Icons.check, size: 16, color: SaaSTheme.primary),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        label,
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
          if (_showCustomCategory) ...[
            const SizedBox(height: SaaSTheme.spaceMd),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customCategoryController,
                    style: SaaSTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'Enter custom category',
                      contentPadding: const EdgeInsets.all(SaaSTheme.spaceSm),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: SaaSTheme.spaceSm),
                IconButton(
                  icon: const Icon(Icons.check, color: SaaSTheme.success),
                  onPressed: () {
                    setState(() => _showCustomCategory = false);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: SaaSTheme.error),
                  onPressed: () {
                    _customCategoryController.clear();
                    setState(() => _showCustomCategory = false);
                  },
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: SaaSTheme.spaceSm),
            TextButton.icon(
              onPressed: () => setState(() => _showCustomCategory = true),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Custom Category'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    return Container(
      margin: const EdgeInsets.only(bottom: SaaSTheme.spaceMd),
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today, size: 20, color: SaaSTheme.primary),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(
                'DATE',
                style: SaaSTheme.caption.copyWith(
                  color: SaaSTheme.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          InkWell(
            onTap: _selectDate,
            borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            child: Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              decoration: BoxDecoration(
                border: Border.all(color: SaaSTheme.border),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event, color: SaaSTheme.textSecondary),
                  const SizedBox(width: SaaSTheme.spaceSm),
                  Text(
                    DateFormat('dd MMMM yyyy').format(_selectedDate),
                    style: SaaSTheme.bodyMedium,
                  ),
                  const Spacer(),
                  const Icon(Icons.arrow_drop_down, color: SaaSTheme.textSecondary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: SaaSTheme.primary,
              onPrimary: Colors.white,
              surface: SaaSTheme.surface,
              onSurface: SaaSTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Widget _buildNotesSection() {
    return Container(
      margin: const EdgeInsets.only(bottom: SaaSTheme.spaceMd),
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        border: Border.all(color: SaaSTheme.border),
        boxShadow: SaaSTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.note, size: 20, color: SaaSTheme.primary),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(
                'NOTES (OPTIONAL)',
                style: SaaSTheme.caption.copyWith(
                  color: SaaSTheme.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          TextFormField(
            controller: _notesController,
            maxLines: 2,
            style: SaaSTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Optional note for this entry...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              ),
              contentPadding: const EdgeInsets.all(SaaSTheme.spaceMd),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    final isPositive = _selectedType == TransactionType.credit;
    
    return SaaSButton(
      label: isPositive ? 'Add Money' : 'Deduct Money',
      onPressed: _isValid ? _submit : null,
      isLoading: _isLoading,
      isExpanded: true,
      variant: isPositive ? ButtonVariant.success : ButtonVariant.destructive,
      icon: isPositive ? Icons.add : Icons.remove,
    );
  }
}