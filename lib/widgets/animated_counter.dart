import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AnimatedCounter extends StatelessWidget {
  final double value;
  final String? prefix;
  final String? suffix;
  final TextStyle? style;
  final Duration duration;
  final int decimalDigits;
  final bool showCurrency;
  final String? currencySymbol;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.prefix,
    this.suffix,
    this.style,
    this.duration = const Duration(milliseconds: 500),
    this.decimalDigits = 0,
    this.showCurrency = false,
    this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, animatedValue, child) {
        String formattedValue;
        if (showCurrency) {
          final format = NumberFormat.currency(
            symbol: currencySymbol ?? '₹',
            decimalDigits: decimalDigits,
          );
          formattedValue = format.format(animatedValue);
        } else {
          final format = NumberFormat('#,##0');
          if (decimalDigits > 0) {
            format.minimumFractionDigits = decimalDigits;
            format.maximumFractionDigits = decimalDigits;
          }
          formattedValue = format.format(animatedValue);
        }

        return Text(
          '${prefix ?? ''}$formattedValue${suffix ?? ''}',
          style: style ??
              const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
        );
      },
    );
  }
}

class AnimatedNumber extends StatefulWidget {
  final num value;
  final TextStyle? style;
  final Duration duration;
  final bool showSign;
  final String? prefix;
  final String? suffix;

  const AnimatedNumber({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 500),
    this.showSign = false,
    this.prefix,
    this.suffix,
  });

  @override
  State<AnimatedNumber> createState() => _AnimatedNumberState();
}

class _AnimatedNumberState extends State<AnimatedNumber>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  num _oldValue = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0,
      end: widget.value.toDouble(),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _oldValue = oldWidget.value;
      _animation = Tween<double>(
        begin: _oldValue.toDouble(),
        end: widget.value.toDouble(),
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ));
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final displayValue = _animation.value;
        String prefix = widget.prefix ?? '';
        
        String sign = '';
        if (widget.showSign && displayValue > 0) {
          sign = '+';
        }

        String suffix = widget.suffix ?? '';
        if (displayValue >= 10000000) {
          suffix = '${(displayValue / 10000000).toStringAsFixed(1)}Cr$suffix';
        } else if (displayValue >= 100000) {
          suffix = '${(displayValue / 100000).toStringAsFixed(1)}L$suffix';
        } else if (displayValue >= 1000) {
          suffix = '${(displayValue / 1000).toStringAsFixed(1)}K$suffix';
        }

        return Text(
          '$prefix$sign${displayValue.toStringAsFixed(0)}$suffix',
          style: widget.style,
        );
      },
    );
  }
}

class AnimatedProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Gradient? gradient;
  final Duration duration;

  const AnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.backgroundColor,
    this.foregroundColor,
    this.gradient,
    this.duration = const Duration(milliseconds: 500),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.grey.shade800,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: value.clamp(0, 1)),
                duration: duration,
                curve: Curves.easeOut,
                builder: (context, animatedValue, child) {
                  return Container(
                    width: constraints.maxWidth * animatedValue,
                    decoration: BoxDecoration(
                      gradient: gradient,
                      color: gradient == null
                          ? (foregroundColor ?? Colors.blue)
                          : null,
                      borderRadius: BorderRadius.circular(height / 2),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
