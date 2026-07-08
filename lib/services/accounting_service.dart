import '../models/models.dart';

/// Accounting helper service for centralized financial calculations
class AccountingService {
  
  /// Calculate pending amount (never negative)
  /// If received > ticket, pending = 0
  static double calculatePending(double ticketAmount, double receivedAmount) {
    if (receivedAmount >= ticketAmount) {
      return 0;
    }
    return ticketAmount - receivedAmount;
  }
  
  /// Calculate profit (only if received > ticket)
  static double calculateProfit(double ticketAmount, double receivedAmount) {
    if (receivedAmount > ticketAmount) {
      return receivedAmount - ticketAmount;
    }
    return 0;
  }
  
  /// Calculate pending and profit together
  static Map<String, double> calculateFinancials(double ticketAmount, double receivedAmount) {
    if (receivedAmount >= ticketAmount) {
      return {
        'pending': 0,
        'profit': receivedAmount - ticketAmount,
      };
    }
    return {
      'pending': ticketAmount - receivedAmount,
      'profit': 0,
    };
  }
  
  /// Get payment status: 0 = Unpaid, 1 = Partial, 2 = Paid, 3 = Profit
  static int getPaymentStatus(double ticketAmount, double receivedAmount) {
    if (receivedAmount <= 0) return 0; // Unpaid
    if (receivedAmount < ticketAmount) return 1; // Partial
    if (receivedAmount == ticketAmount) return 2; // Paid
    return 3; // Profit (overpaid)
  }
  
  /// Get payment status text
  static String getPaymentStatusText(double ticketAmount, double receivedAmount) {
    switch (getPaymentStatus(ticketAmount, receivedAmount)) {
      case 0:
        return 'Pending';
      case 1:
        return 'Partial';
      case 2:
        return 'Completed';
      case 3:
        return 'Profit';
      default:
        return 'Unknown';
    }
  }
  
  /// Fix negative pending values in customer data
  static Customer fixCustomerPending(Customer customer) {
    double totalPending = 0;
    double totalProfit = 0;
    
    // Recalculate from tickets
    if (customer.totalTicketAmount > 0) {
      if (customer.totalPaid > customer.totalTicketAmount) {
        // Overpaid - convert to profit
        totalPending = 0;
        totalProfit = customer.totalPaid - customer.totalTicketAmount;
      } else {
        totalPending = customer.totalTicketAmount - customer.totalPaid;
        totalProfit = 0;
      }
    }
    
    // If existing pending is negative, convert to profit
    if (customer.totalPending < 0) {
      totalProfit = customer.totalPending.abs();
      totalPending = 0;
    }
    
    return customer.copyWith(
      totalPending: totalPending,
      totalProfit: customer.totalProfit + totalProfit,
    );
  }
  
  /// Calculate totals from a list of tickets
  /// Includes both active and cancelled tickets for accurate financial calculations
  static Map<String, double> calculateFromTickets(List<Ticket> tickets) {
    double totalTicketAmount = 0;
    double totalPaid = 0;
    double totalPending = 0;
    double totalProfit = 0;
    double totalRefund = 0;
    
    for (var ticket in tickets) {
      totalTicketAmount += ticket.totalAmount;
      totalPaid += ticket.paidAmount;
      totalRefund += ticket.refundAmount;
      
      if (ticket.status == TicketStatus.cancelled) {
        // For cancelled tickets:
        // - Profit = amount retained from refund (paidAmount - refundAmount)
        final amountRetained = ticket.paidAmount - ticket.refundAmount;
        if (amountRetained > 0) {
          totalProfit += amountRetained;
        }
        
        // Pending is reduced by refund since customer got money back
        final pendingAfterRefund = ticket.totalAmount - amountRetained;
        if (pendingAfterRefund > 0) {
          totalPending += pendingAfterRefund;
        }
      } else {
        // For active tickets (booked/completed):
        final financials = calculateFinancials(ticket.totalAmount, ticket.paidAmount);
        totalPending += financials['pending']!;
        totalProfit += financials['profit']!;
      }
    }
    
    return {
      'totalTicketAmount': totalTicketAmount,
      'totalPaid': totalPaid,
      'totalPending': totalPending.clamp(0, double.infinity),
      'totalProfit': totalProfit,
      'totalRefund': totalRefund,
    };
  }
}
