import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Shimmer loading skeleton widget
/// Replaces standard circular loading indicators with shimmer effect
class ShimmerSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final Widget? child;

  const ShimmerSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.borderRadius = 8,
    this.child,
  });

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
    
    _controller.repeat();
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
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(_animation.value, 0),
              end: Alignment(_animation.value + 1, 0),
              colors: [
                AppTheme.darkCard,
                AppTheme.darkCard.withValues(alpha: 0.5),
                AppTheme.darkCard,
              ],
            ),
          ),
          child: widget.child,
        );
      },
    );
  }
}

/// Shimmer loading card for stats grid
class ShimmerStatsGrid extends StatelessWidget {
  const ShimmerStatsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header shimmer
          const ShimmerSkeleton(
            width: 200,
            height: 32,
            borderRadius: 12,
          ),
          const SizedBox(height: 8),
          const ShimmerSkeleton(
            width: 150,
            height: 16,
            borderRadius: 8,
          ),
          const SizedBox(height: 24),
          
          // Stats cards shimmer
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    const ShimmerSkeleton(
                      height: 130,
                      borderRadius: 16,
                    ),
                    const SizedBox(height: 12),
                    const ShimmerSkeleton(
                      height: 130,
                      borderRadius: 16,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    const ShimmerSkeleton(
                      height: 130,
                      borderRadius: 16,
                    ),
                    const SizedBox(height: 12),
                    const ShimmerSkeleton(
                      height: 130,
                      borderRadius: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Recent activity shimmer
          const ShimmerSkeleton(
            width: 150,
            height: 24,
            borderRadius: 12,
          ),
          const SizedBox(height: 16),
          ...List.generate(3, (index) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: const ShimmerSkeleton(
              height: 80,
              borderRadius: 14,
            ),
          )),
        ],
      ),
    );
  }
}

/// Shimmer loading card for list items
class ShimmerListItem extends StatelessWidget {
  final double height;
  
  const ShimmerListItem({
    super.key,
    this.height = 80,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Avatar shimmer
          const ShimmerSkeleton(
            width: 56,
            height: 56,
            borderRadius: 28,
          ),
          const SizedBox(width: 16),
          // Text shimmer
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerSkeleton(
                  width: 150,
                  height: 18,
                  borderRadius: 8,
                ),
                const SizedBox(height: 8),
                const ShimmerSkeleton(
                  width: 100,
                  height: 14,
                  borderRadius: 8,
                ),
              ],
            ),
          ),
          // Amount shimmer
          const ShimmerSkeleton(
            width: 80,
            height: 24,
            borderRadius: 8,
          ),
        ],
      ),
    );
  }
}

/// Shimmer loading for charts
class ShimmerChart extends StatelessWidget {
  const ShimmerChart({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerSkeleton(
            width: 120,
            height: 20,
            borderRadius: 8,
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ShimmerSkeleton(
                  height: 40.0 + (index % 3) * 30.0,
                  borderRadius: 8,
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }
}