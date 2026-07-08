import '../models/models.dart';

/// Centralized ticket service for all ticket-related calculations and operations
/// This provides a single source of truth for ticket calculations to ensure
/// consistent behavior across the app
class TicketService {
  
  /// Calculate ticket pending amount (never negative)
  /// If paidAmount >= ticketPrice: pending = 0
  /// Else: pending = ticketPrice - paidAmount
  static double calculatePending(double ticketPrice, double paidAmount) {
    if (paidAmount >= ticketPrice) {
      return 0;
    }
    return ticketPrice - paidAmount;
  }

  /// Calculate ticket profit (only when overpaid)
  /// If paidAmount > ticketPrice: profit = paidAmount - ticketPrice
  /// Else: profit = 0
  static double calculateProfit(double ticketPrice, double paidAmount) {
    if (paidAmount > ticketPrice) {
      return paidAmount - ticketPrice;
    }
    return 0;
  }

  /// Calculate both pending and profit together
  /// Returns a map with 'pending' and 'profit' keys
  static Map<String, double> calculateTicket(double ticketPrice, double paidAmount) {
    if (paidAmount >= ticketPrice) {
      return {
        'pending': 0.0,
        'profit': paidAmount - ticketPrice,
      };
    }
    return {
      'pending': ticketPrice - paidAmount,
      'profit': 0.0,
    };
  }

  /// Update payment and recalculate pending/profit
  /// Returns updated ticket with new paidAmount and recalculated values
  static Ticket updatePayment(Ticket ticket, double additionalPayment) {
    final newPaidAmount = ticket.paidAmount + additionalPayment;
    
    return ticket.copyWith(
      paidAmount: newPaidAmount,
      customerPaid: newPaidAmount,
    );
  }

  /// Cancel a ticket and calculate the impact
  /// When cancelled:
  /// - Status becomes cancelled
  /// - Impact removed from active totals
  /// - Refund data is tracked
  static Ticket cancelTicket({
    required Ticket ticket,
    required double refundToCustomer,
    required double refundFromIRCTC,
    String? reason,
    String? cancelledBy,
  }) {
    return ticket.cancel(
      refundToCustomer: refundToCustomer,
      refundFromIRCTC: refundFromIRCTC,
      reason: reason,
      cancelledBy: cancelledBy,
    );
  }

  /// Get dashboard statistics excluding cancelled tickets
  /// 
  /// Business Logic (Firestore-ready, NoSQL-friendly):
  /// - Total Earning = sum of amountPaid (actual cash received)
  /// - Realized Profit = sum of profit getter ONLY for fully paid tickets (pendingAmount == 0)
  /// - Pending = sum of pendingAmount across all tickets
  static DashboardStats getDashboardStats(List<Ticket> tickets) {
    double totalEarning = 0;
    double totalPending = 0;
    double realizedProfit = 0;
    int totalTickets = 0;
    int completedTickets = 0;
    int pendingTickets = 0;
    int cancelledTickets = 0;

    for (var ticket in tickets) {
      if (ticket.status == TicketStatus.cancelled) {
        cancelledTickets++;
        continue;
      }

      totalTickets++;
      
      final amountPaid = ticket.amountPaid;
      
      // Total Earning = sum of amountPaid (actual cash received)
      totalEarning += amountPaid;
      
      // Pending = sum of pendingAmount (sellingPrice - amountPaid)
      totalPending += ticket.pendingAmount;
      
      // Realized Profit = sum of profit getter ONLY for fully paid tickets
      if (ticket.pendingAmount == 0) {
        realizedProfit += ticket.profit;
      }

      if (ticket.isFullyPaid) {
        completedTickets++;
      } else {
        pendingTickets++;
      }
    }

    return DashboardStats(
      totalEarnings: totalEarning,
      totalPending: totalPending,
      totalProfit: realizedProfit,
      totalTickets: totalTickets,
      completedTickets: completedTickets,
      pendingTickets: pendingTickets,
      cancelledTickets: cancelledTickets,
    );
  }

  /// Get weekly earnings (last 7 days)
  static double getWeeklyEarnings(List<Ticket> tickets) {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    
    double total = 0;
    for (var ticket in tickets) {
      if (ticket.status == TicketStatus.cancelled) continue;
      if (ticket.createdAt.isAfter(weekAgo)) {
        total += ticket.paidAmount;
      }
    }
    return total;
  }

  /// Search tickets by customer name (case insensitive)
  static List<Ticket> searchByCustomerName(List<Ticket> tickets, String query) {
    if (query.isEmpty) return tickets;
    final lowerQuery = query.toLowerCase();
    return tickets.where((t) => 
      t.customerName.toLowerCase().contains(lowerQuery)
    ).toList();
  }

  /// Filter tickets by payment status
  static List<Ticket> filterByStatus(List<Ticket> tickets, TicketFilter filter) {
    switch (filter) {
      case TicketFilter.paid:
        return tickets.where((t) => t.isFullyPaid && t.status != TicketStatus.cancelled).toList();
      case TicketFilter.pending:
        return tickets.where((t) => t.hasPendingPayment && t.status != TicketStatus.cancelled).toList();
      case TicketFilter.cancelled:
        return tickets.where((t) => t.status == TicketStatus.cancelled).toList();
      case TicketFilter.all:
        return tickets;
    }
  }

  /// Combined search and filter
  static List<Ticket> searchAndFilter({
    required List<Ticket> tickets,
    String? searchQuery,
    TicketFilter? statusFilter,
  }) {
    var result = tickets;
    
    if (searchQuery != null && searchQuery.isNotEmpty) {
      result = searchByCustomerName(result, searchQuery);
    }
    
    if (statusFilter != null && statusFilter != TicketFilter.all) {
      result = filterByStatus(result, statusFilter);
    }
    
    return result;
  }

  /// Validate payment amount - prevent negative values and null
  static PaymentValidation validatePayment(double? amount) {
    if (amount == null) {
      return PaymentValidation(
        isValid: false,
        error: 'Amount cannot be null',
      );
    }
    
    if (amount <= 0) {
      return PaymentValidation(
        isValid: false,
        error: 'Amount must be greater than zero',
      );
    }
    
    return PaymentValidation(isValid: true);
  }

  /// Validate ticket price - prevent negative values
  static bool isValidTicketPrice(double? price) {
    return price != null && price >= 0;
  }
}

/// Dashboard statistics model
class DashboardStats {
  final double totalEarnings;
  final double totalPending;
  final double totalProfit;
  final int totalTickets;
  final int completedTickets;
  final int pendingTickets;
  final int cancelledTickets;

  DashboardStats({
    required this.totalEarnings,
    required this.totalPending,
    required this.totalProfit,
    required this.totalTickets,
    required this.completedTickets,
    required this.pendingTickets,
    required this.cancelledTickets,
  });
}

/// Ticket filter enum for search/filter functionality
enum TicketFilter {
  all,
  paid,
  pending,
  cancelled,
}

/// Payment validation result
class PaymentValidation {
  final bool isValid;
  final String? error;

  PaymentValidation({
    required this.isValid,
    this.error,
  });
}

/// Analytics data model for basic analytics
class AnalyticsData {
  final int totalTickets;
  final int completedTickets;
  final int pendingTickets;
  final int cancelledTickets;
  final double weeklyEarnings;

  AnalyticsData({
    required this.totalTickets,
    required this.completedTickets,
    required this.pendingTickets,
    required this.cancelledTickets,
    required this.weeklyEarnings,
  });

  /// Get completion rate
  double get completionRate {
    if (totalTickets == 0) return 0;
    return (completedTickets / totalTickets) * 100;
  }
}