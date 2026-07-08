import 'package:flutter_test/flutter_test.dart';
import 'package:agent_app/utils/result.dart';

void main() {
  group('Result', () {
    test('creates success result with data', () {
      final result = Result.success('test data');
      
      expect(result.isSuccess, true);
      expect(result.isError, false);
      expect(result.isLoading, false);
      expect(result.data, 'test data');
    });
    
    test('creates failure result with error', () {
      final error = AppError.validation('Test error');
      final result = Result<String>.failure(error);
      
      expect(result.isSuccess, false);
      expect(result.isError, true);
      expect(result.error.message, 'Test error');
    });
    
    test('creates loading result', () {
      final result = Result<String>.loading();
      
      expect(result.isSuccess, false);
      expect(result.isError, false);
      expect(result.isLoading, true);
    });
    
    test('map transforms success result', () {
      final result = Result.success(10);
      final mapped = result.map((value) => value * 2);
      
      expect(mapped.isSuccess, true);
      expect(mapped.data, 20);
    });
    
    test('map preserves failure', () {
      final error = AppError.validation('Test error');
      final result = Result<int>.failure(error);
      final mapped = result.map((value) => value * 2);
      
      expect(mapped.isError, true);
      expect(mapped.error.message, 'Test error');
    });
    
    test('getOrNull returns data on success', () {
      final result = Result.success('test');
      expect(result.getOrNull(), 'test');
    });
    
    test('getOrNull returns null on failure', () {
      final result = Result<String>.failure(AppError.validation('error'));
      expect(result.getOrNull(), null);
    });
    
    test('getOrElse returns data on success', () {
      final result = Result.success('test');
      expect(result.getOrElse('default'), 'test');
    });
    
    test('getOrElse returns default on failure', () {
      final result = Result<String>.failure(AppError.validation('error'));
      expect(result.getOrElse('default'), 'default');
    });
    
    test('fold handles success', () {
      final result = Result.success(10);
      final value = result.fold(
        onSuccess: (data) => 'Got $data',
        onFailure: (error) => 'Error: ${error.message}',
        onLoading: () => 'Loading',
      );
      
      expect(value, 'Got 10');
    });
    
    test('fold handles failure', () {
      final result = Result<int>.failure(AppError.validation('Test error'));
      final value = result.fold(
        onSuccess: (data) => 'Got $data',
        onFailure: (error) => 'Error: ${error.message}',
        onLoading: () => 'Loading',
      );
      
      expect(value, 'Error: Test error');
    });
  });
  
  group('AppError', () {
    test('creates validation error', () {
      final error = AppError.validation('Invalid input');
      
      expect(error.type, ErrorType.validation);
      expect(error.message, 'Invalid input');
      expect(error.isRecoverable, false);
    });
    
    test('creates network error', () {
      final error = AppError.network('Connection failed');
      
      expect(error.type, ErrorType.network);
      expect(error.message, 'Connection failed');
      expect(error.isRecoverable, true);
    });
    
    test('creates database error', () {
      final error = AppError.database('Query failed');
      
      expect(error.type, ErrorType.database);
      expect(error.isRecoverable, true);
    });
    
    test('creates not found error', () {
      final error = AppError.notFound('Customer', id: '123');
      
      expect(error.type, ErrorType.notFound);
      expect(error.message, 'Customer not found: 123');
    });
    
    test('creates insufficient funds error', () {
      final error = AppError.insufficientFunds(5000, 3000);
      
      expect(error.type, ErrorType.insufficientFunds);
      expect(error.message, contains('Insufficient funds'));
    });
    
    test('userMessage provides friendly text', () {
      final error = AppError.network('Network error');
      expect(error.userMessage, 'Network error. Please check your connection.');
    });
  });
}
