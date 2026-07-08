import '../services/logger_service.dart';

/// Result wrapper class for handling success and error states
/// Provides type-safe error handling with comprehensive error types
sealed class Result<T> {
  const Result();
  
  /// Creates a success result
  factory Result.success(T data, {String? message}) = Success<T>;
  
  /// Creates an error result
  factory Result.failure(AppError error) = Failure<T>;
  
  /// Creates a loading result
  factory Result.loading() = Loading<T>;
  
  /// Check if result is successful
  bool get isSuccess => this is Success<T>;
  
  /// Check if result is an error
  bool get isError => this is Failure<T>;
  
  /// Check if result is loading
  bool get isLoading => this is Loading<T>;
  
  /// Get data if success, throws if not
  T get data {
    if (this is Success<T>) {
      return (this as Success<T>).value;
    }
    throw StateError('Cannot get data from non-success result');
  }
  
  /// Get error if failure, throws if not
  AppError get error {
    if (this is Failure<T>) {
      return (this as Failure<T>).appError;
    }
    throw StateError('Cannot get error from non-failure result');
  }
  
  /// Map over the result
  Result<R> map<R>(R Function(T) mapper) {
    return switch (this) {
      Success<T>(:final value) => Result.success(mapper(value)),
      Failure<T>(:final appError) => Result.failure(appError),
      Loading<T>() => Result.loading(),
    };
  }
  
  /// Map error
  Result<T> mapError(AppError Function(AppError) mapper) {
    return switch (this) {
      Success<T>() => this,
      Failure<T>(:final appError) => Result.failure(mapper(appError)),
      Loading<T>() => this,
    };
  }
  
  /// Get value or null
  T? getOrNull() {
    return switch (this) {
      Success<T>(:final value) => value,
      _ => null,
    };
  }
  
  /// Get value or default
  T getOrElse(T defaultValue) {
    return switch (this) {
      Success<T>(:final value) => value,
      _ => defaultValue,
    };
  }
  
  /// Get value or compute
  T getOrCompute(T Function() computor) {
    return switch (this) {
      Success<T>(:final value) => value,
      _ => computor(),
    };
  }
  
  /// Fold result
  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(AppError error) onFailure,
    required R Function() onLoading,
  }) {
    return switch (this) {
      Success<T>(:final value) => onSuccess(value),
      Failure<T>(:final appError) => onFailure(appError),
      Loading<T>() => onLoading(),
    };
  }
}

/// Success state
class Success<T> extends Result<T> {
  final T value;
  final String? message;
  
  const Success(this.value, {this.message});
  
  @override
  String toString() => 'Success($value)';
}

/// Failure state
class Failure<T> extends Result<T> {
  final AppError appError;
  
  const Failure(this.appError);
  
  @override
  String toString() => 'Failure(${appError.message})';
}

/// Loading state
class Loading<T> extends Result<T> {
  const Loading();
  
  @override
  String toString() => 'Loading()';
}

/// Application error types
enum ErrorType {
  validation,
  network,
  database,
  payment,
  authentication,
  notFound,
  conflict,
  permission,
  unknown,
  cancelled,
  timeout,
  insufficientFunds,
  invalidOperation,
}

/// Application error class
class AppError implements Exception {
  final ErrorType type;
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;
  final Map<String, dynamic>? metadata;
  final DateTime timestamp;
  
  AppError({
    required this.type,
    required this.message,
    this.code,
    this.originalError,
    this.stackTrace,
    this.metadata,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
  
  /// Create validation error
  factory AppError.validation(String message, {Map<String, dynamic>? metadata}) {
    return AppError(
      type: ErrorType.validation,
      message: message,
      metadata: metadata,
    );
  }
  
  /// Create network error
  factory AppError.network(String message, {
    dynamic originalError,
    StackTrace? stackTrace,
  }) {
    return AppError(
      type: ErrorType.network,
      message: message,
      originalError: originalError,
      stackTrace: stackTrace,
    );
  }
  
  /// Create database error
  factory AppError.database(String message, {
    dynamic originalError,
    StackTrace? stackTrace,
    String? code,
  }) {
    return AppError(
      type: ErrorType.database,
      message: message,
      originalError: originalError,
      stackTrace: stackTrace,
      code: code,
    );
  }
  
  /// Create payment error
  factory AppError.payment(String message, {
    dynamic originalError,
    StackTrace? stackTrace,
    String? code,
    Map<String, dynamic>? metadata,
  }) {
    return AppError(
      type: ErrorType.payment,
      message: message,
      originalError: originalError,
      stackTrace: stackTrace,
      code: code,
      metadata: metadata,
    );
  }
  
  /// Create not found error
  factory AppError.notFound(String resource, {String? id}) {
    return AppError(
      type: ErrorType.notFound,
      message: '$resource not found${id != null ? ': $id' : ''}',
      metadata: {'resource': resource, 'id': id},
    );
  }
  
  /// Create conflict error
  factory AppError.conflict(String message, {Map<String, dynamic>? metadata}) {
    return AppError(
      type: ErrorType.conflict,
      message: message,
      metadata: metadata,
    );
  }
  
  /// Create unknown error
  factory AppError.unknown([String? message]) {
    return AppError(
      type: ErrorType.unknown,
      message: message ?? 'An unknown error occurred',
    );
  }
  
  /// Create cancelled error
  factory AppError.cancelled([String? message]) {
    return AppError(
      type: ErrorType.cancelled,
      message: message ?? 'Operation was cancelled',
    );
  }
  
  /// Create timeout error
  factory AppError.timeout([String? message]) {
    return AppError(
      type: ErrorType.timeout,
      message: message ?? 'Operation timed out',
    );
  }
  
  /// Create insufficient funds error
  factory AppError.insufficientFunds(double required, double available) {
    return AppError(
      type: ErrorType.insufficientFunds,
      message: 'Insufficient funds: Required ₹${required.toStringAsFixed(2)}, Available ₹${available.toStringAsFixed(2)}',
      metadata: {'required': required, 'available': available},
    );
  }
  
  /// Create invalid operation error
  factory AppError.invalidOperation(String message, {Map<String, dynamic>? metadata}) {
    return AppError(
      type: ErrorType.invalidOperation,
      message: message,
      metadata: metadata,
    );
  }
  
  /// Check if error is recoverable
  bool get isRecoverable {
    return type == ErrorType.network || 
           type == ErrorType.timeout ||
           type == ErrorType.database;
  }
  
  /// Get user-friendly message
  String get userMessage {
    switch (type) {
      case ErrorType.validation:
        return message;
      case ErrorType.network:
        return 'Network error. Please check your connection.';
      case ErrorType.database:
        return 'Database error. Please try again.';
      case ErrorType.payment:
        return 'Payment error: $message';
      case ErrorType.authentication:
        return 'Authentication failed. Please log in again.';
      case ErrorType.notFound:
        return message;
      case ErrorType.conflict:
        return message;
      case ErrorType.permission:
        return 'Permission denied.';
      case ErrorType.unknown:
        return 'Something went wrong. Please try again.';
      case ErrorType.cancelled:
        return 'Operation cancelled.';
      case ErrorType.timeout:
        return 'Request timed out. Please try again.';
      case ErrorType.insufficientFunds:
        return message;
      case ErrorType.invalidOperation:
        return message;
    }
  }
  
  @override
  String toString() => 'AppError($type: $message)';
}

/// Extension for logging errors
extension AppErrorLogging on AppError {
  /// Log this error
  void log({LogCategory category = LogCategory.general}) {
    logger.error(
      message,
      category: category,
      error: originalError,
      stackTrace: stackTrace,
      data: {
        'type': type.name,
        'code': code,
        'metadata': metadata,
      },
    );
  }
}

/// Async helper extensions for Result
extension AsyncResult<T> on Future<Result<T>> {
  /// Map over the result
  Future<Result<R>> map<R>(R Function(T) mapper) async {
    final result = await this;
    return result.map(mapper);
  }
  
  /// Get value or null
  Future<T?> getOrNull() async {
    final result = await this;
    return result.getOrNull();
  }
  
  /// Get value or default
  Future<T> getOrElse(T defaultValue) async {
    final result = await this;
    return result.getOrElse(defaultValue);
  }
}

/// Try-catch wrapper for synchronous operations
Result<T> tryCatch<T>(
  T Function() operation, {
  String? errorMessage,
  ErrorType errorType = ErrorType.unknown,
}) {
  try {
    return Result.success(operation());
  } catch (e, stackTrace) {
    return Result.failure(AppError(
      type: errorType,
      message: errorMessage ?? e.toString(),
      originalError: e,
      stackTrace: stackTrace,
    ));
  }
}

/// Try-catch wrapper for async operations
Future<Result<T>> tryCatchAsync<T>(
  Future<T> Function() operation, {
  String? errorMessage,
  ErrorType errorType = ErrorType.unknown,
}) async {
  try {
    return Result.success(await operation());
  } catch (e, stackTrace) {
    return Result.failure(AppError(
      type: errorType,
      message: errorMessage ?? e.toString(),
      originalError: e,
      stackTrace: stackTrace,
    ));
  }
}

/// Validation helpers
extension ValidationExtensions on String? {
  /// Validate required field
  Result<String> required([String fieldName = 'Field']) {
    if (this == null || this!.isEmpty) {
      return Result.failure(AppError.validation('$fieldName is required'));
    }
    return Result.success(this!);
  }
  
  /// Validate minimum length
  Result<String> minLength(int length, [String fieldName = 'Field']) {
    if (this == null || this!.length < length) {
      return Result.failure(AppError.validation(
        '$fieldName must be at least $length characters',
        metadata: {'minLength': length, 'actualLength': this?.length ?? 0},
      ));
    }
    return Result.success(this!);
  }
  
  /// Validate maximum length
  Result<String> maxLength(int length, [String fieldName = 'Field']) {
    if (this != null && this!.length > length) {
      return Result.failure(AppError.validation(
        '$fieldName must be at most $length characters',
        metadata: {'maxLength': length, 'actualLength': this?.length ?? 0},
      ));
    }
    return Result.success(this ?? '');
  }
  
  /// Validate numeric value
  Result<double> toDouble([String fieldName = 'Field']) {
    if (this == null || this!.isEmpty) {
      return Result.failure(AppError.validation('$fieldName is required'));
    }
    final value = double.tryParse(this!);
    if (value == null) {
      return Result.failure(AppError.validation('$fieldName must be a valid number'));
    }
    return Result.success(value);
  }
  
  /// Validate integer value
  Result<int> toInt([String fieldName = 'Field']) {
    if (this == null || this!.isEmpty) {
      return Result.failure(AppError.validation('$fieldName is required'));
    }
    final value = int.tryParse(this!);
    if (value == null) {
      return Result.failure(AppError.validation('$fieldName must be a valid integer'));
    }
    return Result.success(value);
  }
}

/// Numeric validation helpers
extension NumericValidation on num? {
  /// Validate positive number
  Result<num> positive([String fieldName = 'Field']) {
    if (this == null || this! <= 0) {
      return Result.failure(AppError.validation('$fieldName must be positive'));
    }
    return Result.success(this!);
  }
  
  /// Validate greater than
  Result<num> greaterThan(num threshold, [String fieldName = 'Field']) {
    if (this == null || this! <= threshold) {
      return Result.failure(AppError.validation(
        '$fieldName must be greater than ${threshold.toStringAsFixed(2)}',
      ));
    }
    return Result.success(this!);
  }
  
  /// Validate less than
  Result<num> lessThan(num threshold, [String fieldName = 'Field']) {
    if (this == null || this! >= threshold) {
      return Result.failure(AppError.validation(
        '$fieldName must be less than ${threshold.toStringAsFixed(2)}',
      ));
    }
    return Result.success(this!);
  }
  
  /// Validate range
  Result<num> inRange(num min, num max, [String fieldName = 'Field']) {
    if (this == null || this! < min || this! > max) {
      return Result.failure(AppError.validation(
        '$fieldName must be between ${min.toStringAsFixed(2)} and ${max.toStringAsFixed(2)}',
      ));
    }
    return Result.success(this!);
  }
}
