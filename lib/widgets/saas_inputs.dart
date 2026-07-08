import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/saas_theme.dart';

/// Custom Input Field - Text field with floating label, validation, icons
class SaaSInputField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final bool enabled;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;

  const SaaSInputField({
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
    this.enabled = true,
    this.autofocus = false,
    this.inputFormatters,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.validator,
    this.focusNode,
  });

  @override
  State<SaaSInputField> createState() => _SaaSInputFieldState();
}

class _SaaSInputFieldState extends State<SaaSInputField> {
  late FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          AnimatedDefaultTextStyle(
            duration: SaaSTheme.animationFast,
            style: _isFocused
                ? SaaSTheme.caption.copyWith(color: SaaSTheme.primary)
                : SaaSTheme.caption,
            child: Text(widget.label!),
          ),
          const SizedBox(height: SaaSTheme.spaceXs),
        ],
        TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          keyboardType: widget.keyboardType,
          obscureText: widget.obscureText,
          maxLines: widget.maxLines,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          onTap: widget.onTap,
          readOnly: widget.readOnly,
          validator: widget.validator,
          style: SaaSTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: widget.hint,
            errorText: widget.errorText,
            prefixIcon: widget.prefixIcon,
            suffixIcon: widget.suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceMd,
              vertical: SaaSTheme.spaceMd,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              borderSide: const BorderSide(color: SaaSTheme.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              borderSide: const BorderSide(color: SaaSTheme.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              borderSide: const BorderSide(color: SaaSTheme.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              borderSide: const BorderSide(color: SaaSTheme.error),
            ),
            filled: true,
            fillColor: widget.enabled ? SaaSTheme.surface : SaaSTheme.surfaceElevated,
          ),
        ),
      ],
    );
  }
}

/// Currency Input Field
class CurrencyInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<double>? onChanged;
  final String? errorText;
  final bool enabled;

  const CurrencyInputField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return SaaSInputField(
      label: label,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      prefixIcon: const Icon(Icons.currency_rupee, color: SaaSTheme.textSecondary),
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
    );
  }
}

/// Custom Button - Primary/Accent/Destructive variants
class SaaSButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isExpanded;

  const SaaSButton({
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
      return SizedBox(
        width: double.infinity,
        child: button,
      );
    }
    return button;
  }

  Widget _buildButton() {
    switch (variant) {
      case ButtonVariant.primary:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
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
          child: _buildContent(Colors.white),
        );
      case ButtonVariant.secondary:
        return OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: SaaSTheme.primary,
            padding: const EdgeInsets.symmetric(
              horizontal: SaaSTheme.spaceLg,
              vertical: SaaSTheme.spaceMd,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
            ),
            side: const BorderSide(color: SaaSTheme.primary),
          ),
          child: _buildContent(SaaSTheme.primary),
        );
      case ButtonVariant.destructive:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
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
          child: _buildContent(Colors.white),
        );
      case ButtonVariant.text:
        return TextButton(
          onPressed: isLoading ? null : onPressed,
          child: _buildContent(SaaSTheme.primary),
        );
      case ButtonVariant.success:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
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
          child: _buildContent(Colors.white),
        );
    }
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

enum ButtonVariant { primary, secondary, destructive, text, success }

/// Custom Chip - For tags/filters, selectable
class SaaSChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final Color? selectedColor;
  final IconData? icon;

  const SaaSChip({
    super.key,
    required this.label,
    this.isSelected = false,
    this.onTap,
    this.selectedColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: SaaSTheme.animationFast,
        padding: const EdgeInsets.symmetric(
          horizontal: SaaSTheme.spaceMd,
          vertical: SaaSTheme.spaceSm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? (selectedColor ?? SaaSTheme.primary).withValues(alpha: 0.15)
              : SaaSTheme.surface,
          borderRadius: BorderRadius.circular(SaaSTheme.radiusFull),
          border: Border.all(
            color: isSelected
                ? (selectedColor ?? SaaSTheme.primary)
                : SaaSTheme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? (selectedColor ?? SaaSTheme.primary)
                    : SaaSTheme.textSecondary,
              ),
              const SizedBox(width: SaaSTheme.spaceXs),
            ],
            Text(
              label,
              style: SaaSTheme.bodySmall.copyWith(
                color: isSelected
                    ? (selectedColor ?? SaaSTheme.primary)
                    : SaaSTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented Control - Toggle between options
class SaaSSegmentedControl<T> extends StatelessWidget {
  final List<T> options;
  final T selectedOption;
  final ValueChanged<T> onOptionSelected;
  final String Function(T) labelBuilder;

  const SaaSSegmentedControl({
    super.key,
    required this.options,
    required this.selectedOption,
    required this.onOptionSelected,
    required this.labelBuilder,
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
          return Expanded(
            child: GestureDetector(
              onTap: () => onOptionSelected(option),
              child: AnimatedContainer(
                duration: SaaSTheme.animationFast,
                padding: const EdgeInsets.symmetric(
                  vertical: SaaSTheme.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? SaaSTheme.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
                  boxShadow: isSelected ? SaaSTheme.cardShadow : null,
                ),
                child: Center(
                  child: Text(
                    labelBuilder(option),
                    style: SaaSTheme.bodySmall.copyWith(
                      color: isSelected
                          ? SaaSTheme.primary
                          : SaaSTheme.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Custom Dialog - Modal with title, content, actions
class SaaSDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget>? actions;
  final bool isDestructive;

  const SaaSDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SaaSTheme.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaaSTheme.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: SaaSTheme.headingSmall.copyWith(
                color: isDestructive ? SaaSTheme.error : SaaSTheme.textPrimary,
              ),
            ),
            const SizedBox(height: SaaSTheme.spaceMd),
            content,
            if (actions != null) ...[
              const SizedBox(height: SaaSTheme.spaceLg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Search Bar
class SaaSSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final bool autofocus;

  const SaaSSearchBar({
    super.key,
    this.controller,
    this.hint = 'Search...',
    this.onChanged,
    this.onClear,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        border: Border.all(color: SaaSTheme.border),
      ),
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        style: SaaSTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: SaaSTheme.bodyMedium.copyWith(color: SaaSTheme.textTertiary),
          prefixIcon: const Icon(Icons.search, color: SaaSTheme.textSecondary),
          suffixIcon: controller?.text.isNotEmpty == true
              ? IconButton(
                  icon: const Icon(Icons.clear, color: SaaSTheme.textSecondary),
                  onPressed: () {
                    controller?.clear();
                    onClear?.call();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: SaaSTheme.spaceMd,
            vertical: SaaSTheme.spaceMd,
          ),
        ),
      ),
    );
  }
}

/// Bottom Sheet
class SaaSBottomSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final List<Widget>? actions;

  const SaaSBottomSheet({
    super.key,
    this.title,
    required this.child,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: SaaSTheme.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SaaSTheme.radiusLg),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: SaaSTheme.spaceSm),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: SaaSTheme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Text(title!, style: SaaSTheme.headingSmall),
            ),
          ],
          Flexible(child: child),
          if (actions != null)
            Padding(
              padding: const EdgeInsets.all(SaaSTheme.spaceMd),
              child: Row(
                children: actions!,
              ),
            ),
        ],
      ),
    );
  }
}

/// Toast Messages
void showSaaSToast(BuildContext context, String message, ToastType type) {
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

/// Date Picker Field
class SaaSDatePicker extends StatelessWidget {
  final String label;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const SaaSDatePicker({
    super.key,
    required this.label,
    this.selectedDate,
    required this.onDateSelected,
    this.firstDate,
    this.lastDate,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showDatePicker(context),
      borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        decoration: BoxDecoration(
          border: Border.all(color: SaaSTheme.border),
          borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: SaaSTheme.textSecondary),
            const SizedBox(width: SaaSTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: SaaSTheme.caption),
                  const SizedBox(height: 2),
                  Text(
                    selectedDate != null
                        ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                        : 'Select date',
                    style: SaaSTheme.bodyMedium.copyWith(
                      color: selectedDate != null
                          ? SaaSTheme.textPrimary
                          : SaaSTheme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: SaaSTheme.textSecondary),
          ],
        ),
      ),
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

/// Dropdown Field
class SaaSDropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final String? errorText;

  const SaaSDropdownField({
    super.key,
    required this.label,
    this.value,
    required this.items,
    this.onChanged,
    this.hint,
    this.errorText,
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
          onChanged: onChanged,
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
              borderSide: const BorderSide(color: SaaSTheme.border),
            ),
            errorText: errorText,
          ),
          style: SaaSTheme.bodyMedium,
          icon: const Icon(Icons.arrow_drop_down),
          dropdownColor: SaaSTheme.surface,
        ),
      ],
    );
  }
}