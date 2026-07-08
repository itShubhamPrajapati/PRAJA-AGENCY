import 'package:flutter/foundation.dart';

/// Central Brain for all financial calculations in the app.
/// 
/// This is the single source of truth for:
/// - totalEarning: Sum of ALL received payments (amountPaid), not selling prices
/// - totalCollectedProfit: Sum of all RECEIVED payments MINUS their respective Cost Prices  
/// - totalPendingAmount: Sum of all Selling Prices MINUS Received Payments
class FinancialEngineController extends ChangeNotifier {
  
  // ==================== SOURCE OF TRUTH VARIABLES ====================
  
  /// Sum of ALL ticket selling prices, regardless of payment status
  double _totalEarning = 0.0;
  double get totalEarning => _totalEarning;
  
  /// Sum of all RECEIVED payments MINUS their respective Cost Prices
  double _totalCollectedProfit = 0.0;
  double get totalCollectedProfit => _totalCollectedProfit;
  
  /// Sum of all Selling Prices MINUS Received Payments
  double _totalPendingAmount = 0.0;
  double get totalPendingAmount => _totalPendingAmount;
  
  // ==================== TICKET TRACKING ====================
  
  /// Map of ticketId -> {costPrice, sellingPrice, receivedAmount}
  final Map<String, _TicketFinancial> _tickets = {};
  
  // ==================== CORE METHODS ====================
  
  /// Add a new ticket to the financial engine.
  /// 
  /// [ticketId] - Unique identifier for the ticket
  /// [costPrice] - The price paid to the railway/provider (e.g., ₹500)
  /// [sellingPrice] - The price charged to the customer (ticketCostPrice + Agent Profit)
  /// [initialPaid] - The initial amount already paid by customer (e.g., at booking)
  /// 
  /// This updates:
  /// - totalEarning += initialPaid (Total Earning = sum of actual cash received)
  /// - totalPendingAmount += sellingPrice - initialPaid (what customer still owes)
  void addTicket({
    required String ticketId,
    required double costPrice,
    required double sellingPrice,
    double initialPaid = 0.0,
  }) {
    _tickets[ticketId] = _TicketFinancial(
      costPrice: costPrice,
      sellingPrice: sellingPrice,
      receivedAmount: initialPaid,
    );
    
    _totalEarning += initialPaid;
    _totalPendingAmount += (sellingPrice - initialPaid).clamp(0.0, double.infinity);
    
    notifyListeners();
    
    debugPrint('📊 FinancialEngine: Ticket added - ID: $ticketId, Cost: ₹$costPrice, Selling: ₹$sellingPrice');
    debugPrint('📊 FinancialEngine: TotalEarning: ₹$_totalEarning, Pending: ₹$_totalPendingAmount, Profit: ₹$_totalCollectedProfit');
  }
  
  /// Receive payment for a ticket.
  /// 
  /// [ticketId] - Unique identifier for the ticket
  /// [amountReceived] - The amount received from customer (e.g., ₹1000)
  /// [costPrice] - The cost price of the ticket (e.g., ₹500)
  /// 
  /// This updates:
  /// - totalPendingAmount -= amountReceived (reduces pending)
  /// - totalCollectedProfit += (amountReceived - costPrice) ONLY when fully paid
  void receivePayment({
    required String ticketId,
    required double amountReceived,
    required double costPrice,
  }) {
    final ticket = _tickets[ticketId];
    if (ticket == null) {
      debugPrint('⚠️ FinancialEngine: Ticket not found - $ticketId');
      return;
    }
    
    final previousReceived = ticket.receivedAmount;
    final newReceived = previousReceived + amountReceived;
    
    final clampedReceived = newReceived.clamp(0.0, ticket.sellingPrice);
    final receivedDelta = clampedReceived - previousReceived;
    final pendingDelta = -receivedDelta;
    
    _tickets[ticketId] = _TicketFinancial(
      costPrice: ticket.costPrice,
      sellingPrice: ticket.sellingPrice,
      receivedAmount: clampedReceived,
    );
    
    _totalPendingAmount = (_totalPendingAmount + pendingDelta).clamp(0.0, double.infinity);
    
    if (clampedReceived >= ticket.sellingPrice) {
      final profit = (clampedReceived - ticket.costPrice).clamp(0.0, double.infinity);
      final previousProfit = (previousReceived - ticket.costPrice).clamp(0.0, double.infinity);
      final newProfitDelta = profit - previousProfit;
      _totalCollectedProfit += newProfitDelta;
    }
    
    notifyListeners();
    
    debugPrint('💰 FinancialEngine: Payment received - ID: $ticketId, Amount: ₹$amountReceived, Cost: ₹$costPrice');
    debugPrint('💰 FinancialEngine: TotalEarning: ₹$_totalEarning, Pending: ₹$_totalPendingAmount, Profit: ₹$_totalCollectedProfit');
  }
  
  /// Update ticket when payment is received (alternative method).
  /// 
  /// [ticketId] - Unique identifier for the ticket
  /// [totalReceived] - Total amount received so far for this ticket
  /// [costPrice] - The cost price of the ticket
  void updateTicketPayment({
    required String ticketId,
    required double totalReceived,
    required double costPrice,
  }) {
    final ticket = _tickets[ticketId];
    if (ticket == null) {
      debugPrint('⚠️ FinancialEngine: Ticket not found - $ticketId');
      return;
    }
    
    final previousReceived = ticket.receivedAmount;
    final sellingPrice = ticket.sellingPrice;
    
    final receivedDelta = totalReceived - previousReceived;
    final pendingDelta = previousReceived - totalReceived;
    
    _tickets[ticketId] = _TicketFinancial(
      costPrice: costPrice,
      sellingPrice: sellingPrice,
      receivedAmount: totalReceived,
    );
    
    _totalPendingAmount = (_totalPendingAmount - pendingDelta).clamp(0.0, double.infinity);
    
    if (totalReceived >= sellingPrice) {
      final profit = (totalReceived - costPrice).clamp(0.0, double.infinity);
      final previousProfit = (previousReceived - costPrice).clamp(0.0, double.infinity);
      final newProfitDelta = profit - previousProfit;
      _totalCollectedProfit += newProfitDelta;
    }
    
    notifyListeners();
    
    debugPrint('💳 FinancialEngine: Payment updated - ID: $ticketId, Total: ₹$totalReceived, Cost: ₹$costPrice');
    debugPrint('💳 FinancialEngine: TotalEarning: ₹$_totalEarning, Pending: ₹$_totalPendingAmount, Profit: ₹$_totalCollectedProfit');
  }
  
  /// Remove/cancel a ticket from the financial engine.
  /// 
  /// [ticketId] - Unique identifier for the ticket
  /// [refundAmount] - Amount refunded to customer (if any)
  /// 
  /// Note: We do NOT remove from _totalEarning because Total Earning
  /// represents the sum of ALL ticket selling prices (including cancelled).
  /// Cancelled tickets still count toward total earning potential.
  void removeTicket({
    required String ticketId,
    double refundAmount = 0.0,
  }) {
    final ticket = _tickets[ticketId];
    if (ticket == null) return;
    
    _totalPendingAmount -= (ticket.sellingPrice - ticket.receivedAmount);
    _totalCollectedProfit -= (ticket.receivedAmount - ticket.costPrice).clamp(0.0, double.infinity);
    
    if (refundAmount > 0) {
      _totalCollectedProfit -= refundAmount;
    }
    
    _tickets.remove(ticketId);
    
    _totalPendingAmount = _totalPendingAmount.clamp(0.0, double.infinity);
    _totalCollectedProfit = _totalCollectedProfit.clamp(0.0, double.infinity);
    
    notifyListeners();
    
    debugPrint('🗑️ FinancialEngine: Ticket removed - ID: $ticketId');
  }
  
  /// Recalculate total profit from scratch based on all tickets.
  void _recalculateTotalProfit() {
    double newTotalProfit = 0.0;
    for (final ticket in _tickets.values) {
      final profit = (ticket.receivedAmount - ticket.costPrice).clamp(0.0, double.infinity);
      newTotalProfit += profit;
    }
    _totalCollectedProfit = newTotalProfit;
  }
  
  /// Reset all financial data.
  void reset() {
    _totalEarning = 0.0;
    _totalCollectedProfit = 0.0;
    _totalPendingAmount = 0.0;
    _tickets.clear();
    notifyListeners();
    
    debugPrint('🔄 FinancialEngine: Reset complete');
  }
  
  /// Get current financial summary.
  Map<String, double> getFinancialSummary() {
    return {
      'totalEarning': _totalEarning,
      'totalCollectedProfit': _totalCollectedProfit,
      'totalPendingAmount': _totalPendingAmount,
      'totalTickets': _tickets.length.toDouble(),
    };
  }
  
  /// Get ticket details by ID.
  _TicketFinancial? getTicketDetails(String ticketId) {
    return _tickets[ticketId];
  }
  
  /// Get all tickets count.
  int get ticketCount => _tickets.length;
  
  /// Debug: Print all tickets.
  void debugPrintAllTickets() {
    debugPrint('=== FINANCIAL ENGINE DEBUG ===');
    for (final entry in _tickets.entries) {
      debugPrint('Ticket: ${entry.key} - Cost: ₹${entry.value.costPrice}, Selling: ₹${entry.value.sellingPrice}, Received: ₹${entry.value.receivedAmount}');
    }
    debugPrint('TotalEarning: ₹$_totalEarning');
    debugPrint('TotalCollectedProfit: ₹$_totalCollectedProfit');
    debugPrint('TotalPendingAmount: ₹$_totalPendingAmount');
    debugPrint('================================');
  }
}

/// Internal class to track individual ticket finances.
class _TicketFinancial {
  final double costPrice;
  final double sellingPrice;
  final double receivedAmount;
  
  _TicketFinancial({
    required this.costPrice,
    required this.sellingPrice,
    required this.receivedAmount,
  });
}