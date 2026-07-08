import 'package:flutter/material.dart';
import '../models/models.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';

/// Customer card widget for displaying customer information
class CustomerCard extends StatelessWidget {
  final Customer customer;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const CustomerCard({
    super.key,
    required this.customer,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar with glassmorphism effect
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    customer.name.isNotEmpty 
                        ? customer.name[0].toUpperCase() 
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Customer info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Customer name in Title Case
                    Text(
                      customer.name.toTitleCase(),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.phone,
                          size: 14,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 4),
                        // Phone number with formatting for readability
                        Text(
                          customer.phoneNumber.formatPhoneNumber(),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[400],
                              ),
                        ),
                      ],
                    ),
                    if (customer.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        customer.notes,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              // Ledger info with proper color coding
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Paid amount - green only if > 0, neutral grey for ₹0
                  _buildLedgerItem(
                    context,
                    'Paid',
                    CurrencyFormatter.formatCurrency(customer.totalPaid),
                    customer.totalPaid > 0 
                        ? AppTheme.successColor // Neon Mint for positive
                        : Colors.grey, // Neutral grey for zero
                  ),
                  const SizedBox(height: 4),
                  // Pending amount - warning color only if > 0
                  if (customer.totalPending > 0)
                    _buildLedgerItem(
                      context,
                      'Pending',
                      CurrencyFormatter.formatCurrency(customer.totalPending),
                      AppTheme.warningColor, // Soft Amber for warnings
                    ),
                  // Refund amount - coral red only if > 0
                  if (customer.totalRefund > 0)
                    _buildLedgerItem(
                      context,
                      'Refund',
                      CurrencyFormatter.formatCurrency(customer.totalRefund),
                      AppTheme.errorColor, // Coral Red for errors
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLedgerItem(
    BuildContext context,
    String label,
    String amount,
    Color color,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[500],
              ),
        ),
        Text(
          amount,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
