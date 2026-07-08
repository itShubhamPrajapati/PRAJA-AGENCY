import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/haptic_util.dart';

class AddCustomerScreen extends StatefulWidget {
  final Customer? customer;
  
  const AddCustomerScreen({super.key, this.customer});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _focusScope = FocusScopeNode();
  
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _aadharController = TextEditingController();
  final _emailController = TextEditingController();
  final _notesController = TextEditingController();
  
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _aadharFocus = FocusNode();
  final _emailFocus = FocusNode();
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  String _selectedCustomerType = 'Regular';
  DateTime? _selectedDateOfBirth;
  
  bool _isExpandedBasic = true;
  bool _isExpandedContact = true;
  bool _isExpandedAdditional = false;
  bool _isExpandedNotes = false;
  
  bool _isLoading = false;
  bool _showSuccessAnimation = false;
  bool _showAadhar = false;
  String? _duplicateWarning;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    _animationController.forward();
    
    _phoneController.addListener(_checkDuplicatePhone);
    
    if (widget.customer != null) {
      _nameController.text = widget.customer!.name;
      _phoneController.text = widget.customer!.phoneNumber;
      _aadharController.text = widget.customer!.aadharNumber ?? '';
      _emailController.text = widget.customer!.email ?? '';
      _notesController.text = widget.customer!.notes;
      _selectedDateOfBirth = widget.customer!.dateOfBirth;
      _selectedCustomerType = widget.customer!.customerType ?? 'Regular';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _aadharController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _aadharFocus.dispose();
    _emailFocus.dispose();
    _focusScope.dispose();
    _scrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _checkDuplicatePhone() async {
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (phone.length == 10 && widget.customer == null) {
      final provider = context.read<AppProvider>();
      final isDuplicate = provider.customers.any(
        (c) => c.phoneNumber.replaceAll(RegExp(r'\D'), '') == phone,
      );
      if (mounted) {
        setState(() {
          _duplicateWarning = isDuplicate ? 'Customer with this phone already exists' : null;
        });
      }
    }
  }

  bool get _isFormValid {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    return name.length >= 3 && phone.length == 10 && _duplicateWarning == null;
  }

  double get _progress {
    int count = 0;
    if (_nameController.text.trim().isNotEmpty) count++;
    if (_phoneController.text.replaceAll(RegExp(r'\D'), '').length == 10) count++;
    if (_aadharController.text.trim().isNotEmpty) count++;
    if (_emailController.text.trim().isNotEmpty) count++;
    if (_selectedDateOfBirth != null) count++;
    if (_selectedCustomerType != 'Regular') count++;
    if (_notesController.text.trim().isNotEmpty) count++;
    return count / 7;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || !_isFormValid) {
      if (_duplicateWarning != null) {
        _showErrorSnackBar('A customer with this phone number already exists');
      } else {
        _showErrorSnackBar('Please fill all required fields');
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final provider = context.read<AppProvider>();
      
      final name = _nameController.text.trim();
      final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
      final aadhar = _aadharController.text.trim();
      final email = _emailController.text.trim();
      final customerType = _selectedCustomerType;
      
      final notes = _notesController.text.trim();
      
      final customer = Customer(
        id: widget.customer?.id,
        name: name,
        phoneNumber: phone,
        aadharNumber: aadhar.isEmpty ? null : aadhar,
        notes: notes,
        email: email.isEmpty ? null : email,
        customerType: customerType == 'Regular' ? null : customerType,
        dateOfBirth: _selectedDateOfBirth,
      );

      if (widget.customer != null) {
        await provider.updateCustomer(customer);
      } else {
        await provider.addCustomer(customer);
      }

      HapticUtil.medium();
      
      setState(() => _showSuccessAnimation = true);
      await Future.delayed(const Duration(milliseconds: 800));
      
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Failed to save customer. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            _buildProgressBar(),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildBasicSection(),
                            const SizedBox(height: 12),
                            _buildContactSection(),
                            const SizedBox(height: 12),
                            _buildAdditionalSection(),
                            const SizedBox(height: 12),
                            _buildNotesSection(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.of(context).pop(),
            color: Colors.white70,
          ),
          Expanded(
            child: Text(
              widget.customer != null ? 'Edit Customer' : 'Add Customer',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(_progress * 100).toInt()}% complete',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _isFormValid ? 'Ready to save' : 'Fill required fields',
                style: TextStyle(
                  fontSize: 12,
                  color: _isFormValid ? AppTheme.successColor : Colors.white38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _progress,
              backgroundColor: AppTheme.darkCard,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
  }) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withValues(alpha: 0.08),
              AppTheme.primaryColor.withValues(alpha: 0.03),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppTheme.primaryColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandableSection({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
    required List<Widget> children,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSectionHeader(
            title: title,
            icon: icon,
            isExpanded: isExpanded,
            onToggle: onToggle,
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(children: children),
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicSection() {
    return _buildExpandableSection(
      title: 'Basic Information',
      icon: Icons.person_outline,
      isExpanded: _isExpandedBasic,
      onToggle: () => setState(() => _isExpandedBasic = !_isExpandedBasic),
      children: [
        _buildNameField(),
        const SizedBox(height: 14),
        _buildPhoneField(),
        if (_duplicateWarning != null) ...[
          const SizedBox(height: 10),
          _buildWarningChip(_duplicateWarning!),
        ],
      ],
    );
  }

  Widget _buildContactSection() {
    return _buildExpandableSection(
      title: 'Contact Details',
      icon: Icons.phone_outlined,
      isExpanded: _isExpandedContact,
      onToggle: () => setState(() => _isExpandedContact = !_isExpandedContact),
      children: [
        _buildEmailField(),
      ],
    );
  }

  Widget _buildAdditionalSection() {
    return _buildExpandableSection(
      title: 'Additional Details',
      icon: Icons.badge_outlined,
      isExpanded: _isExpandedAdditional,
      onToggle: () => setState(() => _isExpandedAdditional = !_isExpandedAdditional),
      children: [
        _buildAadharField(),
        const SizedBox(height: 14),
        _buildDobField(),
        const SizedBox(height: 14),
        _buildCustomerTypeField(),
      ],
    );
  }

  Widget _buildNotesSection() {
    return _buildExpandableSection(
      title: 'Notes',
      icon: Icons.note_outlined,
      isExpanded: _isExpandedNotes,
      onToggle: () => setState(() => _isExpandedNotes = !_isExpandedNotes),
      children: [
        _buildNotesField(),
      ],
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white24),
      prefixIcon: Icon(prefixIcon, color: Colors.white54, size: 20),
      suffixIcon: suffixIcon,
      labelStyle: TextStyle(color: Colors.white54, fontSize: 14),
      filled: true,
      fillColor: AppTheme.darkCard,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.errorColor),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      focusNode: _nameFocus,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      onChanged: (_) => setState(() {}),
      onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return 'Name is required';
        if (value.trim().length < 3) return 'Name must be at least 3 characters';
        return null;
      },
      style: const TextStyle(color: Colors.white),
      decoration: _buildInputDecoration(
        label: 'Full Name',
        hint: 'Enter customer name',
        prefixIcon: Icons.person_outline,
        suffixIcon: _nameController.text.trim().length >= 3
            ? const Icon(Icons.check_circle, color: AppTheme.successColor, size: 20)
            : null,
      ),
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: _phoneController,
      focusNode: _phoneFocus,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      onChanged: (_) {
        setState(() {});
        _checkDuplicatePhone();
      },
      onFieldSubmitted: (_) => _emailFocus.requestFocus(),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Phone number is required';
        final clean = value.replaceAll(RegExp(r'\D'), '');
        if (clean.length != 10) return 'Phone must be exactly 10 digits';
        return null;
      },
      style: const TextStyle(color: Colors.white),
      decoration: _buildInputDecoration(
        label: 'Phone Number',
        hint: 'Enter 10-digit phone',
        prefixIcon: Icons.phone_outlined,
        suffixIcon: _phoneController.text.replaceAll(RegExp(r'\D'), '').length == 10
            ? const Icon(Icons.check_circle, color: AppTheme.successColor, size: 20)
            : null,
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      focusNode: _emailFocus,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      onChanged: (_) => setState(() {}),
      onFieldSubmitted: (_) => _focusScope.unfocus(),
      validator: (value) {
        if (value != null && value.isNotEmpty) {
          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value)) {
            return 'Enter a valid email address';
          }
        }
        return null;
      },
      style: const TextStyle(color: Colors.white),
      decoration: _buildInputDecoration(
        label: 'Email',
        hint: 'customer@email.com',
        prefixIcon: Icons.email_outlined,
        suffixIcon: _emailController.text.contains('@') && _emailController.text.contains('.')
            ? const Icon(Icons.check_circle, color: AppTheme.successColor, size: 20)
            : null,
      ),
    );
  }

  Widget _buildAadharField() {
    return TextFormField(
      controller: _aadharController,
      focusNode: _aadharFocus,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ],
      onChanged: (_) => setState(() {}),
      onFieldSubmitted: (_) => _focusScope.unfocus(),
      validator: (value) {
        if (value != null && value.isNotEmpty && value.length != 12) {
          return 'Aadhar must be exactly 12 digits';
        }
        return null;
      },
      obscureText: !_showAadhar,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Aadhar Number',
        hintText: '12-digit Aadhar number',
        hintStyle: TextStyle(color: Colors.white24),
        prefixIcon: const Icon(Icons.badge_outlined, color: Colors.white54, size: 20),
        labelStyle: TextStyle(color: Colors.white54, fontSize: 14),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_aadharController.text.length == 12)
              const Icon(Icons.check_circle, color: AppTheme.successColor, size: 20)
            else if (_aadharController.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${_aadharController.text.length}/12',
                  style: TextStyle(
                    fontSize: 12,
                    color: _aadharController.text.length == 12
                        ? AppTheme.successColor
                        : Colors.white38,
                  ),
                ),
              ),
            IconButton(
              icon: Icon(
                _showAadhar ? Icons.visibility_off : Icons.visibility,
                size: 20,
                color: Colors.white54,
              ),
              onPressed: () => setState(() => _showAadhar = !_showAadhar),
            ),
          ],
        ),
        filled: true,
        fillColor: AppTheme.darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildDobField() {
    final age = _selectedDateOfBirth != null
        ? DateTime.now().year - _selectedDateOfBirth!.year
        : null;
    
    return InkWell(
      onTap: _selectDob,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.cake_outlined, color: Colors.white54, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date of Birth', style: TextStyle(fontSize: 12, color: Colors.white54)),
                  const SizedBox(height: 4),
                  Text(
                    _selectedDateOfBirth != null
                        ? '${_selectedDateOfBirth!.day}/${_selectedDateOfBirth!.month}/${_selectedDateOfBirth!.year}${age != null ? ' ($age yrs)' : ''}'
                        : 'Select date (optional)',
                    style: TextStyle(
                      fontSize: 15,
                      color: _selectedDateOfBirth != null ? Colors.white : Colors.white38,
                    ),
                  ),
                ],
              ),
            ),
            if (_selectedDateOfBirth != null)
              GestureDetector(
                onTap: () => setState(() => _selectedDateOfBirth = null),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.errorColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.close, size: 16, color: AppTheme.errorColor),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerTypeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Customer Type', style: TextStyle(fontSize: 12, color: Colors.white54)),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildTypePill('Regular', Icons.person_outline, _selectedCustomerType == 'Regular'),
            const SizedBox(width: 8),
            _buildTypePill('VIP', Icons.star, _selectedCustomerType == 'VIP'),
            const SizedBox(width: 8),
            _buildTypePill('Business', Icons.business, _selectedCustomerType == 'Business'),
          ],
        ),
      ],
    );
  }

  Widget _buildTypePill(String type, IconData icon, bool isSelected) {
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _selectedCustomerType = type);
          HapticUtil.light();
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.primaryGradient : null,
            color: isSelected ? null : AppTheme.darkCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.transparent : Colors.white.withValues(alpha: 0.1),
            ),
            boxShadow: isSelected ? [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ] : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.white54,
              ),
              const SizedBox(width: 4),
              Text(
                type,
                style: TextStyle(
                  fontSize: 13,
                  color: isSelected ? Colors.white : Colors.white54,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotesField() {
    return TextFormField(
      controller: _notesController,
      maxLines: 4,
      maxLength: 500,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Add extra details about the customer...',
        hintStyle: TextStyle(color: Colors.white24),
        filled: true,
        fillColor: AppTheme.darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildWarningChip(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.warningColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.warning_amber, color: AppTheme.warningColor, size: 18),
          const SizedBox(width: 8),
          Text(
            message,
            style: TextStyle(fontSize: 13, color: AppTheme.warningColor),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _isFormValid && !_isLoading ? _submit : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              disabledBackgroundColor: AppTheme.darkCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: _isFormValid ? 4 : 0,
              shadowColor: AppTheme.primaryColor.withValues(alpha: 0.4),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_showSuccessAnimation) ...[
                        const Icon(Icons.check_circle, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        widget.customer != null ? 'Update Customer' : 'Save Customer',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectDob() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateOfBirth ?? DateTime(1990),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: AppTheme.darkSurface,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() => _selectedDateOfBirth = date);
    }
  }
}