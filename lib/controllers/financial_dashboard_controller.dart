import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/ticket_service.dart';
import '../utils/formatters.dart';

class FinancialDashboardController extends ChangeNotifier {
  double _walletBalance = 0.0;
  double _totalEarnings = 0.0;
  double _totalProfit = 0.0;
  double _totalPending = 0.0;
  int _completedTickets = 0;
  int _pendingTickets = 0;
  int _cancelledTickets = 0;
  int _totalTickets = 0;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastUpdated;

  double get walletBalance => _walletBalance;
  double get totalEarnings => _totalEarnings;
  double get totalProfit => _totalProfit;
  double get totalPending => _totalPending;
  int get completedTickets => _completedTickets;
  int get pendingTickets => _pendingTickets;
  int get cancelledTickets => _cancelledTickets;
  int get totalTickets => _totalTickets;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastUpdated => _lastUpdated;

  String get formattedEarnings => CurrencyFormatter.formatCurrencyNoDecimals(_totalEarnings);
  String get formattedProfit => CurrencyFormatter.formatCurrencyNoDecimals(_totalProfit);
  String get formattedPending => CurrencyFormatter.formatCurrencyNoDecimals(_totalPending);
  String get formattedWallet => CurrencyFormatter.formatCurrencyNoDecimals(_walletBalance);

  Map<String, int> get ticketCounts => {
    'completed': _completedTickets,
    'pending': _pendingTickets,
    'cancelled': _cancelledTickets,
  };

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void updateWalletBalance(double newValue) {
    _walletBalance = newValue;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }

  void updateEarnings(double newValue) {
    _totalEarnings = newValue;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }

  void updateProfit(double newValue) {
    _totalProfit = newValue;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }

  void updatePending(double newValue) {
    _totalPending = newValue;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }

  void updateTicketCounts(Map<String, int> counts) {
    _completedTickets = counts['completed'] ?? 0;
    _pendingTickets = counts['pending'] ?? 0;
    _cancelledTickets = counts['cancelled'] ?? 0;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }

  void syncFromDashboardStats(DashboardStats stats) {
    _totalEarnings = stats.totalEarnings;
    _totalProfit = stats.totalProfit;
    _totalPending = stats.totalPending;
    _completedTickets = stats.completedTickets;
    _pendingTickets = stats.pendingTickets;
    _cancelledTickets = stats.cancelledTickets;
    _totalTickets = stats.totalTickets;
    _lastUpdated = DateTime.now();
    _errorMessage = null;
    notifyListeners();
  }

  void syncFromProvider({
    required List<Ticket> tickets,
    required List<BookingId> bookingIds,
  }) {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final stats = TicketService.getDashboardStats(tickets);
      _totalEarnings = stats.totalEarnings;
      _totalProfit = stats.totalProfit;
      _totalPending = stats.totalPending;
      _completedTickets = stats.completedTickets;
      _pendingTickets = stats.pendingTickets;
      _cancelledTickets = stats.cancelledTickets;
      _totalTickets = stats.totalTickets;

      _walletBalance = bookingIds.fold(0.0, (sum, bid) => sum + bid.balance);

      _lastUpdated = DateTime.now();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to sync data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void syncFromAppProvider(AppProvider provider) {
    syncFromDashboardStats(provider.dashboardStats);
    
    final walletBalance = provider.bookingIds.fold(0.0, (sum, bid) => sum + bid.balance);
    updateWalletBalance(walletBalance);
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();
    
    await Future.delayed(const Duration(milliseconds: 500));
    
    _isLoading = false;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }

  void reset() {
    _walletBalance = 0.0;
    _totalEarnings = 0.0;
    _totalProfit = 0.0;
    _totalPending = 0.0;
    _completedTickets = 0;
    _pendingTickets = 0;
    _cancelledTickets = 0;
    _totalTickets = 0;
    _isLoading = false;
    _errorMessage = null;
    _lastUpdated = null;
    notifyListeners();
  }
}