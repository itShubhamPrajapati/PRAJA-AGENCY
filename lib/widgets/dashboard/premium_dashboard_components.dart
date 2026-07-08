import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/ticket_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_typography.dart';
import '../../utils/app_design_system.dart';
import '../../utils/formatters.dart';
import '../../utils/haptic_util.dart';
import '../tap_feedback_widgets.dart';

class DashboardHeader extends StatelessWidget implements PreferredSizeWidget {
  final String appName;
  final String greeting;
  final VoidCallback? onSearchTap;
  final VoidCallback? onNotificationTap;
  final int? notificationCount;
  final bool isSearching;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onSearchClose;

  const DashboardHeader({
    super.key,
    required this.appName,
    required this.greeting,
    this.onSearchTap,
    this.onNotificationTap,
    this.notificationCount,
    this.isSearching = false,
    this.searchController,
    this.onSearchChanged,
    this.onSearchClose,
  });

  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppTheme.darkBackground,
      elevation: 0,
      toolbarHeight: 56,
      leadingWidth: 0,
      leading: const SizedBox.shrink(),
      title: isSearching ? _buildSearchField(context) : _buildTitle(),
      actions: _buildActions(context),
    );
  }

  Widget _buildTitle() {
    return Row(
      children: [
        Text(
          appName,
          style: AppTypography.headingMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        const Spacer(),
        Text(
          greeting,
          style: AppTypography.bodyMedium.copyWith(
            color: Colors.grey[400],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: TextField(
        controller: searchController,
        autofocus: true,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search tickets, customers...',
          hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
          prefixIcon: Icon(Icons.search, color: AppTheme.primaryColor, size: 20),
          suffixIcon: searchController?.text.isNotEmpty == true
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                  onPressed: onSearchClose,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        onChanged: onSearchChanged,
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    return [
      IconButton(
        icon: Icon(
          isSearching ? Icons.close : Icons.search,
          color: AppTheme.primaryColor,
        ),
        onPressed: onSearchTap,
      ),
      Stack(
        children: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: AppTheme.primaryColor),
            onPressed: onNotificationTap,
          ),
          if (notificationCount != null && notificationCount! > 0)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppTheme.errorColor,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  '$notificationCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(width: 8),
    ];
  }
}

class SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final String? trend;
  final IconData icon;
  final Color accentColor;
  final Color? backgroundTint;
  final VoidCallback? onTap;
  final bool enableAnimation;

  const SummaryCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.trend,
    required this.icon,
    required this.accentColor,
    this.backgroundTint,
    this.onTap,
    this.enableAnimation = true,
  });

  @override
  Widget build(BuildContext context) {
    final bgTint = backgroundTint ?? accentColor.withValues(alpha: 0.08);
    
    return TapFeedback(
      onTap: onTap,
      enableHaptic: true,
      enableScale: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              bgTint,
              bgTint.withValues(alpha: 0.95),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.15),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                if (trend != null) _buildTrendChip(),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey[400],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTypography.headingMedium.copyWith(
                color: accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: AppTypography.captionSmall.copyWith(
                  color: Colors.grey[500],
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTrendChip() {
    final isPositive = trend?.startsWith('+') ?? false;
    final trendColor = isPositive ? AppTheme.successColor : AppTheme.errorColor;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: trendColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        trend!,
        style: TextStyle(
          color: trendColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class FinancialSummaryGrid extends StatelessWidget {
  final DashboardStats stats;
  final String? walletBalance;
  final String? todayProfit;
  final String? profitTrend;
  final String? pendingTrend;
  final VoidCallback? onWalletTap;
  final VoidCallback? onProfitTap;
  final VoidCallback? onExpensesTap;
  final VoidCallback? onTicketsTap;

  const FinancialSummaryGrid({
    super.key,
    required this.stats,
    this.walletBalance,
    this.todayProfit,
    this.profitTrend,
    this.pendingTrend,
    this.onWalletTap,
    this.onProfitTap,
    this.onExpensesTap,
    this.onTicketsTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.1,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        SummaryCard(
          title: 'Total Earning',
          value: walletBalance ?? CurrencyFormatter.formatCurrencyNoDecimals(stats.totalEarnings),
          subtitle: 'Total selling price',
          icon: Icons.account_balance_wallet,
          accentColor: AppTheme.primaryColor,
          backgroundTint: AppTheme.primaryColor.withValues(alpha: 0.08),
          onTap: onWalletTap,
        ),
        SummaryCard(
          title: 'Realized Profit',
          value: todayProfit ?? CurrencyFormatter.formatCurrencyNoDecimals(stats.totalProfit),
          subtitle: 'In-hand earnings',
          trend: null,
          icon: Icons.trending_up,
          accentColor: AppTheme.successColor,
          backgroundTint: AppTheme.successColor.withValues(alpha: 0.08),
          onTap: onProfitTap,
        ),
        SummaryCard(
          title: 'Pending',
          value: CurrencyFormatter.formatCurrencyNoDecimals(stats.totalPending),
          subtitle: '${stats.pendingTickets} tickets',
          trend: null,
          icon: Icons.schedule,
          accentColor: AppTheme.warningColor,
          backgroundTint: AppTheme.warningColor.withValues(alpha: 0.08),
          onTap: onExpensesTap,
        ),
        SummaryCard(
          title: 'Active Tickets',
          value: '${stats.totalTickets}',
          subtitle: '${stats.completedTickets} completed',
          icon: Icons.confirmation_number,
          accentColor: const Color(0xFFF97316),
          backgroundTint: const Color(0xFFF97316).withValues(alpha: 0.08),
          onTap: onTicketsTap,
        ),
      ],
    );
  }
}

class AnalyticsCard extends StatefulWidget {
  final List<double> weeklyData;
  final List<double> monthlyData;
  final double currentWeekTotal;
  final double previousWeekTotal;
  final String insight;

  const AnalyticsCard({
    super.key,
    required this.weeklyData,
    required this.monthlyData,
    required this.currentWeekTotal,
    required this.previousWeekTotal,
    required this.insight,
  });

  @override
  State<AnalyticsCard> createState() => _AnalyticsCardState();
}

class _AnalyticsCardState extends State<AnalyticsCard> {
  bool _showWeekly = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profit Analytics',
                style: AppTypography.subheadingSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              _buildToggleButtons(),
            ],
          ),
          const SizedBox(height: 20),
          _buildChart(),
          const SizedBox(height: 16),
          _buildInsight(),
        ],
      ),
    );
  }

  Widget _buildToggleButtons() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleChip('Weekly', _showWeekly, () => setState(() => _showWeekly = true)),
          _buildToggleChip('Monthly', !_showWeekly, () => setState(() => _showWeekly = false)),
        ],
      ),
    );
  }

  Widget _buildToggleChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.primaryGradient : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[400],
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildChart() {
    final data = _showWeekly ? widget.weeklyData : widget.monthlyData;
    return SizedBox(
      height: 120,
      child: CustomPaint(
        size: const Size(double.infinity, 120),
        painter: _LineChartPainter(
          data: data,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _buildInsight() {
    final percentChange = widget.previousWeekTotal > 0
        ? ((widget.currentWeekTotal - widget.previousWeekTotal) / widget.previousWeekTotal * 100)
        : 0.0;
    final isPositive = percentChange >= 0;
    
    return Row(
      children: [
        Icon(
          isPositive ? Icons.trending_up : Icons.trending_down,
          color: isPositive ? AppTheme.successColor : AppTheme.errorColor,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            widget.insight,
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.grey[400],
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> data;
  final Color color;

  _LineChartPainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxValue = data.reduce((a, b) => a > b ? a : b);
    final minValue = data.reduce((a, b) => a < b ? a : b);
    final range = maxValue - minValue;
    final stepX = data.length > 1 ? size.width / (data.length - 1) : size.width;
    final heightScale = range > 0 ? (size.height - 20) / range : 1.0;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.3),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();
    final points = <Offset>[];

    for (var i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - ((data[i] - minValue) * heightScale) - 10;
      points.add(Offset(x, y));
    }

    if (points.isNotEmpty) {
      path.moveTo(points[0].dx, points[0].dy);
      fillPath.moveTo(points[0].dx, size.height);
      fillPath.lineTo(points[0].dx, points[0].dy);

      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
        fillPath.lineTo(points[i].dx, points[i].dy);
      }

      fillPath.lineTo(points.last.dx, size.height);
      fillPath.close();

      canvas.drawPath(fillPath, gradientPaint);
      canvas.drawPath(path, linePaint);

      for (final point in points) {
        canvas.drawCircle(
          point,
          4,
          Paint()..color = color,
        );
        canvas.drawCircle(
          point,
          2,
          Paint()..color = AppTheme.darkCard,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class TicketItemTile extends StatelessWidget {
  final Ticket ticket;
  final VoidCallback? onTap;
  final VoidCallback? onPaymentTap;
  final VoidCallback? onCancelTap;

  const TicketItemTile({
    super.key,
    required this.ticket,
    this.onTap,
    this.onPaymentTap,
    this.onCancelTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM');
    final isCancelled = ticket.status == TicketStatus.cancelled;
    final hasPendingPayment = ticket.hasPendingPayment;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _buildStatusIcon(),
                const SizedBox(width: 14),
                Expanded(child: _buildTicketInfo()),
                const SizedBox(width: 12),
                _buildAmountInfo(dateFormat),
              ],
            ),
            if (!isCancelled && ticket.autoStatus != TicketStatus.completed) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: Colors.white10),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (hasPendingPayment)
                    TextButton.icon(
                      onPressed: onPaymentTap,
                      icon: const Icon(Icons.payment, size: 16),
                      label: const Text('Add Payment'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.successColor,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: onCancelTap,
                    icon: const Icon(Icons.cancel, size: 16),
                    label: const Text('Cancel'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.errorColor,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        _getStatusIcon(ticket.status),
        color: Colors.white,
        size: 22,
      ),
    );
  }

  Widget _buildTicketInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ticket.customerName,
          style: AppTypography.bodyMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.route, size: 14, color: Colors.grey[500]),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '${ticket.fromStation} → ${ticket.toStation}',
                style: AppTypography.bodySmall.copyWith(color: Colors.grey[400]),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAmountInfo(DateFormat dateFormat) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          dateFormat.format(ticket.travelDate),
          style: AppTypography.bodySmall.copyWith(color: Colors.grey[400]),
        ),
        const SizedBox(height: 6),
        StatusBadge(status: ticket.autoStatus, compact: true),
      ],
    );
  }

  IconData _getStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return Icons.confirmation_number;
      case TicketStatus.pendingPayment:
        return Icons.pending;
      case TicketStatus.partialPaid:
        return Icons.pending_actions;
      case TicketStatus.completed:
        return Icons.check_circle;
      case TicketStatus.cancelled:
        return Icons.cancel;
    }
  }
}

class ActivityTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String time;
  final double? amount;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onDismissed;

  const ActivityTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.time,
    this.amount,
    required this.icon,
    required this.color,
    this.onTap,
    this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: AppTypography.bodyMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTypography.bodySmall.copyWith(color: Colors.grey[400]),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (amount != null)
              Text(
                CurrencyFormatter.formatCurrency(amount!),
                style: AppTypography.bodyMedium.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            Text(
              time,
              style: AppTypography.captionSmall.copyWith(color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );

    if (onDismissed != null) {
      return Dismissible(
        key: Key('$title$subtitle'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDismissed?.call(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: AppTheme.errorColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        child: content,
      );
    }

    return content;
  }
}

class QuickActionFAB extends StatefulWidget {
  final List<QuickAction> actions;
  final IconData icon;

  const QuickActionFAB({
    super.key,
    required this.actions,
    this.icon = Icons.add,
  });

  @override
  State<QuickActionFAB> createState() => _QuickActionFABState();
}

class _QuickActionFABState extends State<QuickActionFAB>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _controller;
  late Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ...widget.actions.asMap().entries.map((entry) {
          final index = entry.key;
          final action = entry.value;
          return _buildExpandedButton(action, index);
        }),
        const SizedBox(height: 8),
        _buildMainButton(),
      ],
    );
  }

  Widget _buildExpandedButton(QuickAction action, int index) {
    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _expandAnimation.value,
          child: Transform.translate(
            offset: Offset(0, -50 * (1 - _expandAnimation.value)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (action.label != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  action.label!,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                _toggle();
                action.onTap();
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: action.color,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: action.color.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(action.icon, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainButton() {
    return GestureDetector(
      onTap: _toggle,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          _isExpanded ? Icons.close : widget.icon,
          color: Colors.white,
        ),
      ),
    );
  }
}

class QuickAction {
  final IconData icon;
  final String? label;
  final Color color;
  final VoidCallback onTap;

  const QuickAction({
    required this.icon,
    this.label,
    required this.color,
    required this.onTap,
  });
}

class StatusBadge extends StatelessWidget {
  final TicketStatus status;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor();
    final label = _getStatusLabel();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(compact ? 8 : 10),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _getStatusColor() {
    switch (status) {
      case TicketStatus.booked:
        return AppTheme.successColor;
      case TicketStatus.pendingPayment:
      case TicketStatus.partialPaid:
        return AppTheme.warningColor;
      case TicketStatus.completed:
        return AppTheme.primaryColor;
      case TicketStatus.cancelled:
        return AppTheme.errorColor;
    }
  }

  String _getStatusLabel() {
    switch (status) {
      case TicketStatus.booked:
        return 'Booked';
      case TicketStatus.pendingPayment:
        return 'Pending';
      case TicketStatus.partialPaid:
        return 'Partial';
      case TicketStatus.completed:
        return 'Completed';
      case TicketStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class TicketFilterChips extends StatelessWidget {
  final TicketFilter selected;
  final ValueChanged<TicketFilter> onChanged;

  const TicketFilterChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip('All', TicketFilter.all),
          const SizedBox(width: 8),
          _buildChip('Paid', TicketFilter.paid),
          const SizedBox(width: 8),
          _buildChip('Pending', TicketFilter.pending),
          const SizedBox(width: 8),
          _buildChip('Cancelled', TicketFilter.cancelled),
        ],
      ),
    );
  }

  Widget _buildChip(String label, TicketFilter filter) {
    final isSelected = selected == filter;
    return GestureDetector(
      onTap: () => onChanged(filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.primaryGradient : null,
          color: isSelected ? null : AppTheme.darkCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : AppTheme.primaryColor.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[400],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTypography.subheadingSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: AppTypography.bodyMedium.copyWith(color: Colors.grey[400]),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}