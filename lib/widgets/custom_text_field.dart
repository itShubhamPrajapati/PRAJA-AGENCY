import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';

/// Custom text field with floating label animation and error states
class CustomTextField extends StatefulWidget {
  /// Controller for the text field
  final TextEditingController? controller;

  /// Label text displayed above the field
  final String label;

  /// Hint text displayed when field is empty
  final String? hint;

  /// Error message to display
  final String? errorText;

  /// Whether the field is enabled
  final bool enabled;

  /// Whether to obscure text (for passwords)
  final bool obscureText;

  /// Keyboard type
  final TextInputType keyboardType;

  /// Input formatters
  final List<TextInputFormatter>? inputFormatters;

  /// Callback when text changes
  final ValueChanged<String>? onChanged;

  /// Callback when submitted
  final ValueChanged<String>? onSubmitted;

  /// Prefix icon
  final IconData? prefixIcon;

  /// Suffix icon
  final IconData? suffixIcon;

  /// Callback when suffix icon is tapped
  final VoidCallback? onSuffixIconTap;

  /// Maximum lines
  final int maxLines;

  /// Border radius (default is 12)
  final double borderRadius;

  /// Focus node
  final FocusNode? focusNode;

  /// Autofill hints
  final List<String>? autofillHints;

  /// Text input action
  final TextInputAction? textInputAction;

  const CustomTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.errorText,
    this.enabled = true,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconTap,
    this.maxLines = 1,
    this.borderRadius = 12.0,
    this.focusNode,
    this.autofillHints,
    this.textInputAction,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _labelAnimation;
  late Animation<double> _borderColorAnimation;
  late FocusNode _focusNode;
  bool _isFocused = false;
  String? _currentError;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);

    _currentError = widget.errorText;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _labelAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _borderColorAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    // Check if label should be floating initially
    if (widget.controller != null && widget.controller!.text.isNotEmpty) {
      _animationController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(CustomTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorText != oldWidget.errorText) {
      setState(() {
        _currentError = widget.errorText;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });

    final shouldFloat =
        _focusNode.hasFocus || (widget.controller?.text.isNotEmpty ?? false);

    if (shouldFloat && _animationController.value == 0.0) {
      _animationController.forward();
    } else if (!shouldFloat && _animationController.value == 1.0) {
      _animationController.reverse();
    }

    if (_focusNode.hasFocus) {
      HapticUtil.light();
    }
  }

  Color _getBorderColor(BuildContext context) {
    final hasError = _currentError != null && _currentError!.isNotEmpty;

    if (hasError) {
      return AppTheme.errorColor;
    }

    if (_isFocused) {
      return AppTheme.primaryColor;
    }

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300;
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _currentError != null && _currentError!.isNotEmpty;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _labelAnimation,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                boxShadow: _isFocused
                    ? [
                        BoxShadow(
                          color: _getBorderColor(context).withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                obscureText: widget.obscureText,
                keyboardType: widget.keyboardType,
                inputFormatters: widget.inputFormatters,
                onChanged: (value) {
                  setState(() {
                    if (value.isNotEmpty && _animationController.value == 0.0) {
                      _animationController.forward();
                    } else if (value.isEmpty && !_focusNode.hasFocus) {
                      _animationController.reverse();
                    }
                  });
                  widget.onChanged?.call(value);
                },
                onSubmitted: widget.onSubmitted,
                maxLines: widget.maxLines,
                autofillHints: widget.autofillHints,
                textInputAction: widget.textInputAction,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    color: Colors.grey,
                  ),
                  prefixIcon: widget.prefixIcon != null
                      ? Icon(
                          widget.prefixIcon,
                          color: _isFocused
                              ? AppTheme.primaryColor
                              : Colors.grey,
                        )
                      : null,
                  suffixIcon: widget.suffixIcon != null
                      ? GestureDetector(
                          onTap: () {
                            HapticUtil.light();
                            widget.onSuffixIconTap?.call();
                          },
                          child: Icon(
                            widget.suffixIcon,
                            color: _isFocused
                                ? AppTheme.primaryColor
                                : Colors.grey,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: isDarkMode ? AppTheme.darkCard : Colors.grey.shade100,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: widget.maxLines > 1 ? 16 : 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    borderSide: BorderSide(
                      color: _getBorderColor(context),
                      width: _isFocused || hasError ? 2 : 1,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    borderSide: BorderSide(
                      color: _getBorderColor(context),
                      width: _isFocused || hasError ? 2 : 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    borderSide: BorderSide(
                      color: _getBorderColor(context),
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    borderSide: const BorderSide(
                      color: AppTheme.errorColor,
                      width: 2,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    borderSide: const BorderSide(
                      color: AppTheme.errorColor,
                      width: 2,
                    ),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    borderSide: BorderSide(
                      color: Colors.grey.shade600,
                      width: 1,
                    ),
                  ),
                  label: AnimatedBuilder(
                    animation: _labelAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          0,
                          -20 * _labelAnimation.value,
                        ),
                        child: Opacity(
                          opacity: 1 - _labelAnimation.value * 0.5,
                          child: Text(
                            widget.label,
                            style: AppTypography.labelMedium.copyWith(
                              color: hasError
                                  ? AppTheme.errorColor
                                  : (_isFocused
                                      ? AppTheme.primaryColor
                                      : Colors.grey),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  floatingLabelStyle: AppTypography.labelSmall.copyWith(
                    color: hasError
                        ? AppTheme.errorColor
                        : (_isFocused ? AppTheme.primaryColor : Colors.grey),
                  ),
                ),
              ),
            );
          },
        ),
        // Error text with animation
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: hasError
              ? Padding(
                  key: ValueKey(_currentError),
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(
                    _currentError!,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppTheme.errorColor,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}