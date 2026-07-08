import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/saas_theme.dart';

enum FormFieldState { normal, focused, error, success }

class FormSectionCard extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Widget child;
  final bool isExpanded;
  final VoidCallback? onExpandToggle;

  const FormSectionCard({
    super.key,
    this.title,
    this.icon,
    required this.child,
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
          if (title != null)
            InkWell(
              onTap: onExpandToggle,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(SaaSTheme.radiusLg),
              ),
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
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(SaaSTheme.radiusLg),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon ?? Icons.widgets, size: 20, color: SaaSTheme.primary),
                    const SizedBox(width: SaaSTheme.spaceSm),
                    Expanded(
                      child: Text(
                        title!.toUpperCase(),
                        style: SaaSTheme.caption.copyWith(
                          color: SaaSTheme.primary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    if (onExpandToggle != null)
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: SaaSTheme.animationFast,
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          size: 20,
                          color: SaaSTheme.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: child,
            )
          else
            Padding(
              padding: const EdgeInsets.only(
                left: SaaSTheme.spaceMd,
                right: SaaSTheme.spaceMd,
                bottom: SaaSTheme.spaceMd,
              ),
              child: Row(
                children: [
                  Expanded(child: child),
                  const SizedBox(width: SaaSTheme.spaceSm),
                  Icon(
                    Icons.check_circle,
                    color: SaaSTheme.success,
                    size: 20,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class PremiumTextField extends StatefulWidget {
  final String label;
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
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  final FocusNode? focusNode;
  final String? Function(String?)? validator;
  final bool showCharCount;
  final bool autoCapitalize;

  const PremiumTextField({
    super.key,
    required this.label,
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
    this.inputFormatters,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.focusNode,
    this.validator,
    this.showCharCount = false,
    this.autoCapitalize = false,
  });

  @override
  State<PremiumTextField> createState() => _PremiumTextFieldState();
}

class _PremiumTextFieldState extends State<PremiumTextField>
    with SingleTickerProviderStateMixin {
  late FocusNode _focusNode;
  late AnimationController _animationController;
  late Animation<double> _borderAnimation;
  late Animation<double> _glowAnimation;
  FormFieldState _fieldState = FormFieldState.normal;
  String? _currentError;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _borderAnimation = Tween<double>(begin: 1.0, end: 2.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _glowAnimation = Tween<double>(begin: 0.0, end: 8.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      if (_focusNode.hasFocus) {
        _fieldState = FormFieldState.focused;
        _animationController.forward();
      } else {
        _fieldState = _currentError != null
            ? FormFieldState.error
            : FormFieldState.normal;
        _animationController.reverse();
      }
    });
  }

  void _validate(String? value) {
    if (widget.validator != null) {
      final error = widget.validator!(value);
      setState(() {
        _currentError = error;
        _fieldState = error != null
            ? FormFieldState.error
            : (_focusNode.hasFocus
                ? FormFieldState.focused
                : FormFieldState.normal);
      });
    }
  }

  Color get _borderColor {
    switch (_fieldState) {
      case FormFieldState.focused:
        return SaaSTheme.primary;
      case FormFieldState.error:
        return SaaSTheme.error;
      case FormFieldState.success:
        return SaaSTheme.success;
      default:
        return SaaSTheme.border;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AnimatedDefaultTextStyle(
                  duration: SaaSTheme.animationFast,
                  style: _focusNode.hasFocus
                      ? SaaSTheme.caption.copyWith(color: SaaSTheme.primary)
                      : SaaSTheme.caption,
                  child: Text(widget.label),
                ),
                if (widget.maxLength != null && widget.showCharCount)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: widget.controller ?? TextEditingController(),
                    builder: (context, value, child) {
                      return Text(
                        '${value.text.length}/${widget.maxLength}',
                        style: SaaSTheme.caption.copyWith(
                          color: value.text.length >= widget.maxLength!
                              ? SaaSTheme.error
                              : SaaSTheme.textTertiary,
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: SaaSTheme.spaceXs),
            AnimatedContainer(
              duration: SaaSTheme.animationFast,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                boxShadow: _fieldState == FormFieldState.focused
                    ? [
                        BoxShadow(
                          color: SaaSTheme.primary.withValues(alpha: 0.15),
                          blurRadius: _glowAnimation.value,
                          spreadRadius: 0,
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
                inputFormatters: widget.inputFormatters,
                onChanged: _validate,
                onTap: widget.onTap,
                readOnly: widget.readOnly,
                validator: widget.validator,
                style: SaaSTheme.bodyMedium,
                textCapitalization: widget.autoCapitalize
                    ? TextCapitalization.words
                    : TextCapitalization.none,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  errorText: _currentError,
                  prefixIcon: widget.prefixIcon,
                  suffixIcon: _buildSuffixIcon(),
                  counterText: widget.showCharCount ? null : '',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: SaaSTheme.spaceMd,
                    vertical: SaaSTheme.spaceMd,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(color: _borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(color: _borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(
                      color: _borderColor,
                      width: _borderAnimation.value,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                    borderSide: BorderSide(
                      color: _borderColor,
                      width: _borderAnimation.value,
                    ),
                  ),
                  filled: true,
                  fillColor: widget.enabled ? SaaSTheme.surface : SaaSTheme.surfaceElevated,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget? _buildSuffixIcon() {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    
    if (_fieldState == FormFieldState.success && _currentError == null) {
      return const Icon(Icons.check_circle, color: SaaSTheme.success, size: 20);
    }
    if (_fieldState == FormFieldState.error && _currentError != null) {
      return const Icon(Icons.error_outline, color: SaaSTheme.error, size: 20);
    }
    return null;
  }
}

class PhoneTextField extends StatefulWidget {
  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final bool enabled;

  const PhoneTextField({
    super.key,
    required this.label,
    this.controller,
    this.onChanged,
    this.validator,
    this.enabled = true,
  });

  @override
  State<PhoneTextField> createState() => _PhoneTextFieldState();
}

class _PhoneTextFieldState extends State<PhoneTextField> {
  String _phoneValue = '';

  @override
  Widget build(BuildContext context) {
    return PremiumTextField(
      label: widget.label,
      controller: widget.controller,
      hint: 'Enter 10-digit phone number',
      keyboardType: TextInputType.phone,
      prefixIcon: const Icon(Icons.phone, color: SaaSTheme.textSecondary),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      onChanged: (value) {
        _phoneValue = value;
        _formatPhoneNumber(value);
        widget.onChanged?.call(_phoneValue);
      },
      validator: widget.validator,
      enabled: widget.enabled,
      autoCapitalize: false,
    );
  }

  void _formatPhoneNumber(String value) {
    if (value.length == 10) {
      final formatted =
          '+91 ${value.substring(0, 5)} ${value.substring(5)}';
      if (widget.controller != null && widget.controller!.text != formatted) {
        final selection = widget.controller!.selection;
        widget.controller!.text = formatted;
        widget.controller!.selection = selection;
      }
    }
  }
}

class CurrencyField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<double>? onChanged;
  final String? errorText;
  final bool enabled;
  final String? hint;

  const CurrencyField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    this.hint,
  });

  @override
  State<CurrencyField> createState() => _CurrencyFieldState();
}

class _CurrencyFieldState extends State<CurrencyField> {
  static final _formatter = FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'));

  @override
  Widget build(BuildContext context) {
    return PremiumTextField(
      label: widget.label,
      hint: widget.hint ?? '0.00',
      controller: widget.controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      prefixIcon: const Icon(Icons.currency_rupee, color: SaaSTheme.textSecondary),
      inputFormatters: [_formatter],
      onChanged: (value) {
        final amount = double.tryParse(value) ?? 0;
        widget.onChanged?.call(amount);
      },
      errorText: widget.errorText,
      enabled: widget.enabled,
    );
  }
}

class AnimatedToggleRow<T> extends StatelessWidget {
  final List<T> options;
  final T selectedOption;
  final ValueChanged<T> onOptionSelected;
  final String Function(T) labelBuilder;
  final IconData Function(T)? iconBuilder;
  final Color Function(T)? colorBuilder;

  const AnimatedToggleRow({
    super.key,
    required this.options,
    required this.selectedOption,
    required this.onOptionSelected,
    required this.labelBuilder,
    this.iconBuilder,
    this.colorBuilder,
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
          final isSelected = option == selectedOption;
          final color = colorBuilder?.call(option) ?? SaaSTheme.primary;

          return Expanded(
            child: GestureDetector(
              onTap: () => onOptionSelected(option),
              child: AnimatedContainer(
                duration: SaaSTheme.animationFast,
                curve: SaaSTheme.animationCurve,
                padding: const EdgeInsets.symmetric(
                  vertical: SaaSTheme.spaceMd,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
                  border: isSelected
                      ? Border.all(color: color.withValues(alpha: 0.3))
                      : null,
                  boxShadow: isSelected ? SaaSTheme.cardShadow : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (iconBuilder != null) ...[
                      Icon(
                        iconBuilder!.call(option),
                        size: 18,
                        color: isSelected ? color : SaaSTheme.textSecondary,
                      ),
                      const SizedBox(width: SaaSTheme.spaceSm),
                    ],
                    AnimatedDefaultTextStyle(
                      duration: SaaSTheme.animationFast,
                      style: SaaSTheme.bodySmall.copyWith(
                        color: isSelected ? color : SaaSTheme.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      child: Text(labelBuilder(option)),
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

class MultiSelectChips extends StatelessWidget {
  final List<String> options;
  final List<String> selectedOptions;
  final ValueChanged<String> onOptionToggled;
  final Color? selectedColor;

  const MultiSelectChips({
    super.key,
    required this.options,
    required this.selectedOptions,
    required this.onOptionToggled,
    this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: SaaSTheme.spaceSm,
      runSpacing: SaaSTheme.spaceSm,
      children: options.map((option) {
        final isSelected = selectedOptions.contains(option);
        final color = selectedColor ?? SaaSTheme.primary;

        return GestureDetector(
          onTap: () => onOptionToggled(option),
          child: AnimatedContainer(
            duration: SaaSTheme.animationFast,
            curve: SaaSTheme.animationCurve,
            padding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceMd,
              vertical: SaaSTheme.spaceSm,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.15)
                  : SaaSTheme.surface,
              borderRadius: BorderRadius.circular(SaaSTheme.radiusFull),
              border: Border.all(
                color: isSelected ? color : SaaSTheme.border,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: isSelected ? SaaSTheme.cardShadow : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.0 : 0.0,
                  duration: SaaSTheme.animationFast,
                  child: Icon(
                    Icons.check,
                    size: 16,
                    color: color,
                  ),
                ),
                const SizedBox(width: SaaSTheme.spaceXs),
                Text(
                  option,
                  style: SaaSTheme.bodySmall.copyWith(
                    color: isSelected ? color : SaaSTheme.textSecondary,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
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

class LivePreviewBanner extends StatelessWidget {
  final String title;
  final String value;
  final bool isPositive;
  final IconData icon;

  const LivePreviewBanner({
    super.key,
    required this.title,
    required this.value,
    required this.isPositive,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? SaaSTheme.success : SaaSTheme.error;

    return AnimatedContainer(
      duration: SaaSTheme.animationNormal,
      curve: SaaSTheme.animationCurve,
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
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: SaaSTheme.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: SaaSTheme.caption,
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: SaaSTheme.animationFast,
                  style: SaaSTheme.bodyLarge.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                  child: Text(value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfitIndicatorBox extends StatelessWidget {
  final double profit;
  final bool showLabel;
  final bool animate;

  const ProfitIndicatorBox({
    super.key,
    required this.profit,
    this.showLabel = true,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final isProfit = profit >= 0;
    final color = isProfit ? SaaSTheme.success : SaaSTheme.error;
    final icon = isProfit ? Icons.trending_up : Icons.trending_down;
    final label = isProfit ? 'Profit' : 'Loss';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: profit),
      duration: animate ? const Duration(milliseconds: 500) : Duration.zero,
      builder: (context, value, child) {
        final displayValue = value.abs();

        return Container(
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
              color: color.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: SaaSTheme.spaceSm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showLabel)
                    Text(
                      label,
                      style: SaaSTheme.caption.copyWith(color: color),
                    ),
                  Text(
                    '${isProfit ? '+' : '-'}₹${displayValue.toStringAsFixed(0)}',
                    style: SaaSTheme.numberLarge.copyWith(color: color),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class SearchableDropdown<T> extends StatefulWidget {
  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) itemLabelBuilder;
  final String Function(T)? subtitleBuilder;
  final Widget Function(T)? trailingBuilder;
  final String? hint;
  final String? Function(T?)? validator;
  final Future<List<T>> Function(String)? onSearch;
  final bool showAddButton;
  final VoidCallback? onAddNew;

  const SearchableDropdown({
    super.key,
    required this.label,
    this.value,
    required this.items,
    required this.onChanged,
    required this.itemLabelBuilder,
    this.subtitleBuilder,
    this.trailingBuilder,
    this.hint,
    this.validator,
    this.onSearch,
    this.showAddButton = false,
    this.onAddNew,
  });

  @override
  State<SearchableDropdown<T>> createState() => _SearchableDropdownState<T>();
}

class _SearchableDropdownState<T> extends State<SearchableDropdown<T>> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  bool _isExpanded = false;
  List<T> _filteredItems = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _filteredItems = List.from(widget.items);
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        setState(() => _isExpanded = false);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    if (query.isEmpty) {
      setState(() => _filteredItems = List.from(widget.items));
    } else {
      setState(() {
        _filteredItems = widget.items.where((item) {
          final label = widget.itemLabelBuilder(item).toLowerCase();
          return label.contains(query.toLowerCase());
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: SaaSTheme.caption),
        const SizedBox(height: SaaSTheme.spaceXs),
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Container(
            padding: const EdgeInsets.all(SaaSTheme.spaceMd),
            decoration: BoxDecoration(
              border: Border.all(color: SaaSTheme.border),
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: SaaSTheme.textSecondary, size: 20),
                const SizedBox(width: SaaSTheme.spaceSm),
                Expanded(
                  child: widget.value != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.itemLabelBuilder(widget.value as T),
                              style: SaaSTheme.bodyMedium,
                            ),
                            if (widget.subtitleBuilder != null)
                              Text(
                                widget.subtitleBuilder!(widget.value as T),
                                style: SaaSTheme.caption,
                              ),
                          ],
                        )
                      : Text(
                          widget.hint ?? 'Select...',
                          style: SaaSTheme.bodyMedium.copyWith(
                            color: SaaSTheme.textTertiary,
                          ),
                        ),
                ),
                if (widget.value != null && widget.trailingBuilder != null)
                  widget.trailingBuilder!(widget.value as T),
                const SizedBox(width: SaaSTheme.spaceSm),
                AnimatedRotation(
                  turns: _isExpanded ? 0.5 : 0,
                  duration: SaaSTheme.animationFast,
                  child: const Icon(
                    Icons.keyboard_arrow_down,
                    color: SaaSTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isExpanded) ...[
          const SizedBox(height: SaaSTheme.spaceSm),
          Container(
            padding: const EdgeInsets.all(SaaSTheme.spaceSm),
            decoration: BoxDecoration(
              color: SaaSTheme.surface,
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              border: Border.all(color: SaaSTheme.border),
              boxShadow: SaaSTheme.elevatedShadow,
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: SaaSTheme.bodySmall,
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: SaaSTheme.spaceSm,
                    ),
                  ),
                  onChanged: _onSearch,
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      final isSelected = item == widget.value;

                      return InkWell(
                        onTap: () {
                          widget.onChanged(item);
                          setState(() => _isExpanded = false);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(SaaSTheme.spaceSm),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? SaaSTheme.primary.withValues(alpha: 0.1)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.itemLabelBuilder(item),
                                      style: SaaSTheme.bodySmall.copyWith(
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                    if (widget.subtitleBuilder != null)
                                      Text(
                                        widget.subtitleBuilder!(item),
                                        style: SaaSTheme.caption,
                                      ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: SaaSTheme.primary,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (widget.showAddButton)
                  InkWell(
                    onTap: widget.onAddNew,
                    child: Container(
                      padding: const EdgeInsets.all(SaaSTheme.spaceSm),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: SaaSTheme.border),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add,
                            size: 18,
                            color: SaaSTheme.primary,
                          ),
                          const SizedBox(width: SaaSTheme.spaceSm),
                          Text(
                            'Add New',
                            style: SaaSTheme.bodySmall.copyWith(
                              color: SaaSTheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

enum ButtonVariant { primary, success, destructive }

class FormSubmitButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isExpanded;
  final ButtonVariant variant;

  const FormSubmitButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isExpanded = true,
    this.variant = ButtonVariant.primary,
  });

  @override
  Widget build(BuildContext context) {
    final button = _buildButton();

    if (isExpanded) {
      return SizedBox(
        width: double.infinity,
        child: button,
      );
    }
    return button;
  }

  Widget _buildButton() {
    final isDisabled = isLoading || onPressed == null;
    
    switch (variant) {
      case ButtonVariant.primary:
        return ElevatedButton(
          onPressed: isDisabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: SaaSTheme.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceLg,
              vertical: SaaSTheme.spaceMd,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            ),
          ),
          child: _buildContent(),
        );
      case ButtonVariant.success:
        return ElevatedButton(
          onPressed: isDisabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: SaaSTheme.success,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceLg,
              vertical: SaaSTheme.spaceMd,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            ),
          ),
          child: _buildContent(),
        );
      case ButtonVariant.destructive:
        return ElevatedButton(
          onPressed: isDisabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: SaaSTheme.error,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceLg,
              vertical: SaaSTheme.spaceMd,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            ),
          ),
          child: _buildContent(),
        );
    }
  }

  Widget _buildContent() {
    if (isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }
    return Text(label);
  }
}