import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/saas_theme.dart';

/// Enterprise-grade form input field with floating labels, validation, and animations
class EnterpriseInputField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final int? maxLength;
  final bool enabled;
  final bool autofocus;
  final bool autocorrect;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onEditingComplete;
  final bool readOnly;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final bool showCharacterCount;
  final bool animateOnFocus;
  final TextStyle? textStyle;

  const EnterpriseInputField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.autofocus = false,
    this.autocorrect = true,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.onChanged,
    this.onTap,
    this.onEditingComplete,
    this.readOnly = false,
    this.validator,
    this.focusNode,
    this.textInputAction,
    this.showCharacterCount = false,
    this.animateOnFocus = true,
    this.textStyle,
  });

  @override
  State<EnterpriseInputField> createState() => _EnterpriseInputFieldState();
}

class _EnterpriseInputFieldState extends State<EnterpriseInputField>
    with SingleTickerProviderStateMixin {
  late FocusNode _focusNode;
  late AnimationController _animationController;
  late Animation<double> _borderAnimation;
  late Animation<Color?> _colorAnimation;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
    
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    
    _borderAnimation = Tween<double>(begin: 1.0, end: 2.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _colorAnimation = ColorTween(
      begin: SaaSTheme.border,
      end: SaaSTheme.primary,
    ).animate(_animationController);
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
    
    if (_focusNode.hasFocus) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: _isFocused
                ? SaaSTheme.caption.copyWith(color: hasError ? SaaSTheme.error : SaaSTheme.primary)
                : (hasError ? SaaSTheme.caption.copyWith(color: SaaSTheme.error) : SaaSTheme.caption),
            child: Text(widget.label!),
          ),
          const SizedBox(height: SaaSTheme.spaceXs),
        ],
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                boxShadow: _isFocused
                    ? [
                        BoxShadow(
                          color: (hasError ? SaaSTheme.error : SaaSTheme.primary).withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: TextFormField(
                controller: widget.controller,
                focusNode: _focusNode,
                keyboardType: widget.keyboardType,
                obscureText: widget.obscureText,
                maxLines: widget.maxLines,
                maxLength: widget.maxLength,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                autocorrect: widget.autocorrect,
                textCapitalization: widget.textCapitalization,
                inputFormatters: widget.inputFormatters,
                onChanged: widget.onChanged,
                onTap: widget.onTap,
                onEditingComplete: widget.onEditingComplete,
                readOnly: widget.readOnly,
                validator: widget.validator,
                textInputAction: widget.textInputAction,
style: widget.textStyle ?? SaaSTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.textTertiary),
                  prefixIcon: widget.prefixIcon,
                  suffixIcon: widget.suffixIcon,
                  counterText: widget.showCharacterCount ? null : '',
                  counterStyle: SaaSTheme.caption,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: SaaSTheme.spaceMd,
                    vertical: SaaSTheme.spaceMd,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(
                      color: hasError ? SaaSTheme.error : SaaSTheme.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(
                      color: hasError ? SaaSTheme.error : _colorAnimation.value ?? SaaSTheme.border,
                      width: _borderAnimation.value,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(
                      color: hasError ? SaaSTheme.error : SaaSTheme.primary,
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: const BorderSide(color: SaaSTheme.error),
                  ),
                  filled: true,
                  fillColor: widget.enabled ? SaaSTheme.surface : SaaSTheme.surfaceElevated,
                ),
              ),
            );
          },
        ),
        if (hasError)
          AnimatedOpacity(
            opacity: hasError ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Padding(
              padding: const EdgeInsets.only(top: SaaSTheme.spaceXs, left: SaaSTheme.spaceXs),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 14, color: SaaSTheme.error),
                  const SizedBox(width: 4),
                  Text(
                    widget.errorText!,
                    style: SaaSTheme.caption.copyWith(color: SaaSTheme.error),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Currency input field with formatting
class CurrencyInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<double>? onChanged;
  final String? errorText;
  final bool enabled;
  final bool large;

  const CurrencyInputField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return EnterpriseInputField(
      label: label,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      prefixIcon: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          '₹',
          style: large
              ? SaaSTheme.numberLarge.copyWith(color: SaaSTheme.textSecondary)
              : SaaSTheme.bodyLarge.copyWith(color: SaaSTheme.textSecondary),
        ),
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      onChanged: (value) {
        if (onChanged != null) {
          final amount = double.tryParse(value) ?? 0;
          onChanged!(amount);
        }
      },
      errorText: errorText,
      enabled: enabled,
      textStyle: large ? SaaSTheme.numberLarge : null,
    );
  }
}

/// Enterprise section card with header and content
class SectionCard extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget child;
  final Color? accentColor;
  final bool isExpanded;
  final VoidCallback? onExpandToggle;

  const SectionCard({
    super.key,
    required this.title,
    this.icon,
    required this.child,
    this.accentColor,
    this.isExpanded = true,
    this.onExpandToggle,
  });

  @override
  Widget build(BuildContext context) {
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
          // Header
          InkWell(
            onTap: onExpandToggle,
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(SaaSTheme.radiusLg),
              bottom: isExpanded ? Radius.zero : const Radius.circular(SaaSTheme.radiusLg),
            ),
            child: Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(SaaSTheme.spaceSm),
                    decoration: BoxDecoration(
                      color: (accentColor ?? SaaSTheme.primary).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: accentColor ?? SaaSTheme.primary,
                    ),
                  ),
                  const SizedBox(width: SaaSTheme.spaceSm),
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      style: SaaSTheme.label.copyWith(
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                        color: accentColor ?? SaaSTheme.textSecondary,
                      ),
                    ),
                  ),
                  if (onExpandToggle != null)
                    AnimatedRotation(
                      turns: isExpanded ? 0 : 0.5,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.keyboard_arrow_down, size: 20),
                    ),
                ],
              ),
            ),
          ),
          // Content
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(
                SaaSTheme.spaceMd,
                0,
                SaaSTheme.spaceMd,
                SaaSTheme.spaceMd,
              ),
              child: child,
            ),
            crossFadeState: isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

/// Animated toggle selector for binary choices
class ToggleSelector extends StatelessWidget {
  final List<ToggleOption> options;
  final String selectedOption;
  final ValueChanged<String> onOptionSelected;
  final Color? activeColor;

  const ToggleSelector({
    super.key,
    required this.options,
    required this.selectedOption,
    required this.onOptionSelected,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SaaSTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      ),
      child: Row(
        children: options.map((option) {
          final isSelected = option.value == selectedOption;
          final color = activeColor ?? SaaSTheme.primary;
          
          return Expanded(
            child: GestureDetector(
              onTap: () => onOptionSelected(option.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(
                  vertical: SaaSTheme.spaceSm + 4,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? color : Colors.transparent,
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
                  boxShadow: isSelected ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ] : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (option.icon != null) ...[
                      Icon(
                        option.icon,
                        size: 18,
                        color: isSelected ? Colors.white : SaaSTheme.textSecondary,
                      ),
                      const SizedBox(width: SaaSTheme.spaceXs),
                    ],
                    Text(
                      option.label,
                      style: SaaSTheme.bodySmall.copyWith(
                        color: isSelected ? Colors.white : SaaSTheme.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ToggleOption {
  final String label;
  final String value;
  final IconData? icon;

  const ToggleOption({
    required this.label,
    required this.value,
    this.icon,
  });
}

/// Multi-select chip selector with animations
class ChipSelector extends StatelessWidget {
  final List<ChipOption> options;
  final List<String> selectedValues;
  final ValueChanged<List<String>> onSelectionChanged;
  final bool allowMultiple;
  final Color? selectedColor;

  const ChipSelector({
    super.key,
    required this.options,
    required this.selectedValues,
    required this.onSelectionChanged,
    this.allowMultiple = true,
    this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: SaaSTheme.spaceSm,
      runSpacing: SaaSTheme.spaceSm,
      children: options.map((option) {
        final isSelected = selectedValues.contains(option.value);
        
        return GestureDetector(
          onTap: () {
            if (allowMultiple) {
              final newSelection = List<String>.from(selectedValues);
              if (isSelected) {
                newSelection.remove(option.value);
              } else {
                newSelection.add(option.value);
              }
              onSelectionChanged(newSelection);
            } else {
              onSelectionChanged([option.value]);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceMd,
              vertical: SaaSTheme.spaceSm,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? (selectedColor ?? SaaSTheme.primary)
                  : SaaSTheme.surface,
              borderRadius: BorderRadius.circular(SaaSTheme.radiusFull),
              border: Border.all(
                color: isSelected
                    ? (selectedColor ?? SaaSTheme.primary)
                    : SaaSTheme.border,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: (selectedColor ?? SaaSTheme.primary).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected)
                  Padding(
                    padding: const EdgeInsets.only(right: SaaSTheme.spaceXs),
                    child: Icon(
                      Icons.check,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                if (option.icon != null && !isSelected)
                  Padding(
                    padding: const EdgeInsets.only(right: SaaSTheme.spaceXs),
                    child: Icon(
                      option.icon,
                      size: 16,
                      color: SaaSTheme.textSecondary,
                    ),
                  ),
                Text(
                  option.label,
                  style: SaaSTheme.bodySmall.copyWith(
                    color: isSelected ? Colors.white : SaaSTheme.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class ChipOption {
  final String label;
  final String value;
  final IconData? icon;

  const ChipOption({
    required this.label,
    required this.value,
    this.icon,
  });
}

/// Profit/Loss indicator with dynamic animations
class ProfitIndicatorBox extends StatelessWidget {
  final double profit;
  final double? costPrice;
  final double? sellingPrice;
  final bool showBreakdown;

  const ProfitIndicatorBox({
    super.key,
    required this.profit,
    this.costPrice,
    this.sellingPrice,
    this.showBreakdown = true,
  });

  @override
  Widget build(BuildContext context) {
    final isProfit = profit >= 0;
    final color = isProfit ? SaaSTheme.success : SaaSTheme.error;
    final gradient = isProfit ? SaaSTheme.successGradient : SaaSTheme.errorGradient;
    
    return Container(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Icon(
                  isProfit ? Icons.trending_up : Icons.trending_down,
                  key: ValueKey(isProfit),
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: SaaSTheme.spaceSm),
              Text(
                isProfit ? 'PROFIT' : 'LOSS',
                style: SaaSTheme.label.copyWith(
                  color: Colors.white,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceSm),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: profit.abs()),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Text(
                '₹${value.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
          if (showBreakdown && costPrice != null && sellingPrice != null) ...[
            const SizedBox(height: SaaSTheme.spaceSm),
            Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceSm),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBreakdownItem('Cost', '₹${costPrice!.toStringAsFixed(0)}'),
                  const Icon(Icons.arrow_forward, color: Colors.white70, size: 16),
                  _buildBreakdownItem('Selling', '₹${sellingPrice!.toStringAsFixed(0)}'),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBreakdownItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Live preview box for wallet entries
class LivePreviewBox extends StatelessWidget {
  final String message;
  final bool isPositive;

  const LivePreviewBox({
    super.key,
    required this.message,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? SaaSTheme.success : SaaSTheme.error;
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              isPositive ? Icons.add_circle : Icons.remove_circle,
              key: ValueKey(isPositive),
              color: color,
            ),
          ),
          const SizedBox(width: SaaSTheme.spaceSm),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 300),
              style: SaaSTheme.bodyMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
              child: Text(message),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom date picker field
class DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String? errorText;

  const DatePickerField({
    super.key,
    required this.label,
    this.selectedDate,
    required this.onDateSelected,
    this.firstDate,
    this.lastDate,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SaaSTheme.caption),
        const SizedBox(height: SaaSTheme.spaceXs),
        InkWell(
          onTap: () => _showDatePicker(context),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
          child: Container(
            padding: const EdgeInsets.all(SaaSTheme.spaceMd),
            decoration: BoxDecoration(
              border: Border.all(
                color: errorText != null ? SaaSTheme.error : SaaSTheme.border,
              ),
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              color: SaaSTheme.surface,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 20,
                  color: SaaSTheme.textSecondary,
                ),
                const SizedBox(width: SaaSTheme.spaceSm),
                Expanded(
                  child: Text(
                    selectedDate != null
                        ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                        : 'Select date',
                    style: SaaSTheme.bodyMedium.copyWith(
                      color: selectedDate != null
                          ? SaaSTheme.textPrimary
                          : SaaSTheme.textTertiary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down,
                  color: SaaSTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: SaaSTheme.spaceXs, left: SaaSTheme.spaceXs),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 14, color: SaaSTheme.error),
                const SizedBox(width: 4),
                Text(
                  errorText!,
                  style: SaaSTheme.caption.copyWith(color: SaaSTheme.error),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _showDatePicker(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: firstDate ?? DateTime(2020),
      lastDate: lastDate ?? DateTime(2030),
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
      onDateSelected(date);
    }
  }
}

/// Custom dropdown field
class DropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final String? errorText;
  final bool enabled;

  const DropdownField({
    super.key,
    required this.label,
    this.value,
    required this.items,
    this.onChanged,
    this.hint,
    this.errorText,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SaaSTheme.caption),
        const SizedBox(height: SaaSTheme.spaceXs),
        DropdownButtonFormField<T>(
          value: value,
          items: items,
          onChanged: enabled ? onChanged : null,
          hint: hint != null
              ? Text(hint!, style: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.textTertiary))
              : null,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceMd,
              vertical: SaaSTheme.spaceMd,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              borderSide: BorderSide(color: errorText != null ? SaaSTheme.error : SaaSTheme.border),
            ),
            errorText: errorText,
          ),
          style: SaaSTheme.bodyMedium,
          icon: const Icon(Icons.arrow_drop_down),
          dropdownColor: SaaSTheme.surface,
          isExpanded: true,
        ),
      ],
    );
  }
}

/// Enterprise primary button with loading state
class EnterpriseButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isExpanded;

  const EnterpriseButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = _buildButton();
    
    if (isExpanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  Widget _buildButton() {
    Color backgroundColor;
    Color foregroundColor;
    
    switch (variant) {
      case ButtonVariant.primary:
        backgroundColor = SaaSTheme.primary;
        foregroundColor = Colors.white;
        break;
      case ButtonVariant.secondary:
        backgroundColor = Colors.transparent;
        foregroundColor = SaaSTheme.primary;
        break;
      case ButtonVariant.destructive:
        backgroundColor = SaaSTheme.error;
        foregroundColor = Colors.white;
        break;
      case ButtonVariant.success:
        backgroundColor = SaaSTheme.success;
        foregroundColor = Colors.white;
        break;
    }

    if (variant == ButtonVariant.secondary) {
      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: foregroundColor,
          padding: const EdgeInsets.symmetric(
            horizontal: SaaSTheme.spaceLg,
            vertical: SaaSTheme.spaceMd,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
          ),
          side: BorderSide(color: foregroundColor),
        ),
        child: _buildContent(foregroundColor),
      );
    }

    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(
          horizontal: SaaSTheme.spaceLg,
          vertical: SaaSTheme.spaceMd,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
        elevation: variant == ButtonVariant.primary ? 2 : 0,
      ),
      child: _buildContent(foregroundColor),
    );
  }

  Widget _buildContent(Color color) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: SaaSTheme.spaceSm),
          Text(label),
        ],
      );
    }

    return Text(label);
  }
}

enum ButtonVariant { primary, secondary, destructive, success }

/// Searchable dropdown for customers
class CustomerSearchDropdown extends StatelessWidget {
  final List<CustomerOption> customers;
  final CustomerOption? selectedCustomer;
  final ValueChanged<CustomerOption?> onCustomerSelected;
  final VoidCallback? onAddNewCustomer;
  final String? errorText;

  const CustomerSearchDropdown({
    super.key,
    required this.customers,
    this.selectedCustomer,
    required this.onCustomerSelected,
    this.onAddNewCustomer,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Customer', style: SaaSTheme.caption),
        const SizedBox(height: SaaSTheme.spaceXs),
        PopupMenuButton<CustomerOption?>(
          offset: const Offset(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
          ),
          itemBuilder: (context) => [
            ...customers.map((customer) => PopupMenuItem(
              value: customer,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: customer.color,
                    child: Text(
                      customer.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: SaaSTheme.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(customer.name, style: SaaSTheme.bodyMedium),
                        Text(customer.phone, style: SaaSTheme.caption),
                      ],
                    ),
                  ),
                ],
              ),
            )),
            if (onAddNewCustomer != null)
              PopupMenuItem(
                value: null,
                child: Row(
                  children: [
                    Icon(Icons.add, color: SaaSTheme.primary, size: 20),
                    const SizedBox(width: SaaSTheme.spaceSm),
                    Text(
                      'Add New Customer',
                      style: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.primary),
                    ),
                  ],
                ),
              ),
          ],
          onSelected: (customer) {
            if (customer == null && onAddNewCustomer != null) {
              onAddNewCustomer!();
            } else {
              onCustomerSelected(customer);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(SaaSTheme.spaceMd),
            decoration: BoxDecoration(
              border: Border.all(
                color: errorText != null ? SaaSTheme.error : SaaSTheme.border,
              ),
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              color: SaaSTheme.surface,
            ),
            child: Row(
              children: [
                if (selectedCustomer != null) ...[
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: selectedCustomer!.color,
                    child: Text(
                      selectedCustomer!.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: SaaSTheme.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(selectedCustomer!.name, style: SaaSTheme.bodyMedium),
                        Text(selectedCustomer!.phone, style: SaaSTheme.caption),
                      ],
                    ),
                  ),
                ] else
                  Expanded(
                    child: Text(
                      'Select Customer',
                      style: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.textTertiary),
                    ),
                  ),
                const Icon(Icons.arrow_drop_down, color: SaaSTheme.textSecondary),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: SaaSTheme.spaceXs, left: SaaSTheme.spaceXs),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 14, color: SaaSTheme.error),
                const SizedBox(width: 4),
                Text(
                  errorText!,
                  style: SaaSTheme.caption.copyWith(color: SaaSTheme.error),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class CustomerOption {
  final String id;
  final String name;
  final String phone;
  final String initials;
  final Color color;

  CustomerOption({
    required this.id,
    required this.name,
    required this.phone,
    required this.initials,
    required this.color,
  });
}

/// Form wrapper with validation state
class EnterpriseForm extends StatelessWidget {
  final Widget child;
  final GlobalKey<FormState>? formKey;
  final VoidCallback? onSubmit;
  final Widget? submitButton;

  const EnterpriseForm({
    super.key,
    required this.child,
    this.formKey,
    this.onSubmit,
    this.submitButton,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          child,
          if (submitButton != null) ...[
            const SizedBox(height: SaaSTheme.spaceLg),
            submitButton!,
          ],
        ],
      ),
    );
  }
}

/// Show toast message
void showEnterpriseToast(BuildContext context, String message, ToastType type) {
  final color = switch (type) {
    ToastType.success => SaaSTheme.success,
    ToastType.error => SaaSTheme.error,
    ToastType.warning => SaaSTheme.warning,
    ToastType.info => SaaSTheme.primary,
  };

  final icon = switch (type) {
    ToastType.success => Icons.check_circle,
    ToastType.error => Icons.error,
    ToastType.warning => Icons.warning,
    ToastType.info => Icons.info,
  };

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: SaaSTheme.spaceSm),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      ),
      margin: const EdgeInsets.all(SaaSTheme.spaceMd),
    ),
  );
}

enum ToastType { success, error, warning, info }