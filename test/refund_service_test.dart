import 'package:flutter_test/flutter_test.dart';
import 'package:agent_app/services/refund_service.dart';
import 'package:agent_app/models/models.dart';

void main() {
  group('RefundCalculation', () {
    test('calculates profit when refund is less than paid amount', () {
      final result = refundService.calculateRefund(
        ticketTotalAmount: 5000,
        amountPaid: 5000,
        refundAmountGiven: 4000,
      );
      
      expect(result.isProfit, true);
      expect(result.profitLoss, 1000);
      expect(result.agentCost, 5000);
      expect(result.expectedRefund, 5000);
      expect(result.actualRefund, 4000);
    });
    
    test('calculates loss when refund is more than paid amount', () {
      final result = refundService.calculateRefund(
        ticketTotalAmount: 5000,
        amountPaid: 5000,
        refundAmountGiven: 6000,
      );
      
      expect(result.isProfit, false);
      expect(result.profitLoss, 1000);
      expect(result.actualRefund, 6000);
    });
    
    test('calculates zero profit/loss when refund equals paid amount', () {
      final result = refundService.calculateRefund(
        ticketTotalAmount: 5000,
        amountPaid: 5000,
        refundAmountGiven: 5000,
      );
      
      expect(result.isProfit, true);
      expect(result.profitLoss, 0);
    });
    
    test('handles zero refund correctly', () {
      final result = refundService.calculateRefund(
        ticketTotalAmount: 5000,
        amountPaid: 5000,
        refundAmountGiven: 0,
      );
      
      expect(result.isProfit, true);
      expect(result.profitLoss, 5000);
    });
    
    test('generates correct breakdown string', () {
      final result = refundService.calculateRefund(
        ticketTotalAmount: 5000,
        amountPaid: 5000,
        refundAmountGiven: 4000,
      );
      
      expect(result.breakdown, contains('Ticket Amount: ₹5000.00'));
      expect(result.breakdown, contains('Amount Paid: ₹5000.00'));
      expect(result.breakdown, contains('Refund Given: ₹4000.00'));
      expect(result.breakdown, contains('Profit: ₹1000.00'));
    });
  });
  
  group('RefundService', () {
    test('provides singleton instance', () {
      final service1 = RefundService();
      final service2 = RefundService();
      
      expect(identical(service1, service2), true);
    });
  });
}
