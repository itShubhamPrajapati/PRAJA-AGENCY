import 'package:flutter_test/flutter_test.dart';
import 'package:agent_app/services/payment_service.dart';
import 'package:agent_app/models/models.dart';
import 'package:agent_app/utils/result.dart';

void main() {
  group('PaymentValidation', () {
    final paymentService = PaymentService();
    
    test('validates valid payment amount', () {
      final result = paymentService.validatePayment(
        amount: 1000,
        method: 'cash',
      );
      
      expect(result.isSuccess, true);
      expect(result.data.isValid, true);
      expect(result.data.isOverpayment, false);
    });
    
    test('rejects zero payment amount', () {
      final result = paymentService.validatePayment(
        amount: 0,
        method: 'cash',
      );
      
      expect(result.isError, true);
      expect(result.error.type, ErrorType.validation);
    });
    
    test('rejects negative payment amount', () {
      final result = paymentService.validatePayment(
        amount: -100,
        method: 'cash',
      );
      
      expect(result.isError, true);
      expect(result.error.type, ErrorType.validation);
    });
    
    test('rejects amount exceeding maximum', () {
      final result = paymentService.validatePayment(
        amount: 2000000,
        method: 'cash',
      );
      
      expect(result.isError, true);
      expect(result.error.type, ErrorType.validation);
    });
    
    test('rejects invalid payment method', () {
      final result = paymentService.validatePayment(
        amount: 1000,
        method: 'invalid_method',
      );
      
      expect(result.isError, true);
      expect(result.error.type, ErrorType.validation);
    });
    
    test('detects overpayment correctly', () {
      final result = paymentService.validatePayment(
        amount: 3000,
        method: 'cash',
        ticketPrice: 2000,
        currentPaid: 500,
      );
      
      expect(result.isSuccess, true);
      expect(result.data.isOverpayment, true);
      expect(result.data.overpaymentAmount, 500);
    });
    
    test('allows small overpayment within threshold', () {
      final result = paymentService.validatePayment(
        amount: 1550,
        method: 'cash',
        ticketPrice: 1500,
        currentPaid: 0,
      );
      
      expect(result.isSuccess, true);
    });
  });
  
  group('PaymentValidationResult', () {
    test('creates valid result', () {
      final result = PaymentValidationResult(
        isValid: true,
      );
      
      expect(result.isValid, true);
      expect(result.isOverpayment, false);
      expect(result.warning, null);
    });
    
    test('creates overpayment result', () {
      final result = PaymentValidationResult(
        isValid: true,
        isOverpayment: true,
        overpaymentAmount: 500,
        remainingAmount: 1500,
        warning: 'Test warning',
      );
      
      expect(result.isValid, true);
      expect(result.isOverpayment, true);
      expect(result.overpaymentAmount, 500);
      expect(result.warning, 'Test warning');
    });
  });
  
  group('BatchPaymentRequest', () {
    test('creates valid request', () {
      final request = BatchPaymentRequest(
        ticketId: 'ticket-123',
        amount: 1000,
        method: PaymentMethod.cash,
        notes: 'Test payment',
      );
      
      expect(request.ticketId, 'ticket-123');
      expect(request.amount, 1000);
      expect(request.method, PaymentMethod.cash);
      expect(request.notes, 'Test payment');
    });
    
    test('allows null notes', () {
      final request = BatchPaymentRequest(
        ticketId: 'ticket-123',
        amount: 1000,
        method: PaymentMethod.upi,
      );
      
      expect(request.notes, null);
    });
  });
}
