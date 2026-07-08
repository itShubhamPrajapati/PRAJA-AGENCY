import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/pnr_model.dart';

class PnrService {
  static const String _baseUrl = 'irctc-indian-railway-pnr-status.p.rapidapi.com';
  static const String _endpoint = '/getPNRStatus';
  static const Duration _timeout = Duration(seconds: 10);
  
  // Cache for recently fetched PNRs
  static final Map<String, PnrModel> _pnrCache = {};
  static const Duration _cacheExpiry = Duration(minutes: 5);

  final http.Client _client;

  PnrService({http.Client? client}) : _client = client ?? http.Client();

  /// Fetch PNR details from API
  /// Returns PnrModel on success, null on failure
  Future<PnrModel?> fetchPNR(String pnr) async {
    // Validate PNR number
    if (!_isValidPnr(pnr)) {
      throw PnrServiceException(
        message: 'Invalid PNR number. PNR must be 10 digits.',
        errorType: PnrErrorType.invalidPnr,
      );
    }

    // Check cache first
    final cached = _getCachedPnr(pnr);
    if (cached != null) {
      return cached;
    }

    // Get API key from environment
    final apiKey = _getApiKey();
    if (apiKey == null) {
      throw PnrServiceException(
        message: 'API key not configured. Please check environment settings.',
        errorType: PnrErrorType.serverError,
      );
    }

    try {
      final response = await _makeRequest(pnr, apiKey).timeout(_timeout);
      
      // Handle successful response
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        
        // Check for API-level errors
        if (json['status'] == false || json['error'] != null) {
          final errorMsg = json['message'] ?? json['error'] ?? 'Unknown error';
          if (errorMsg.toString().contains('not found')) {
            throw PnrServiceException(
              message: 'PNR not found. Please verify the PNR number.',
              errorType: PnrErrorType.notFound,
            );
          }
          throw PnrServiceException(
            message: errorMsg.toString(),
            errorType: PnrErrorType.serverError,
            statusCode: response.statusCode,
          );
        }

        final pnrModel = PnrModel.fromJson(json);
        
        // Cache the result
        _cachePnr(pnr, pnrModel);
        
        return pnrModel;
      } 
      // Handle 404 - PNR not found
      else if (response.statusCode == 404) {
        throw PnrServiceException(
          message: 'PNR number not found. Please verify and try again.',
          errorType: PnrErrorType.notFound,
          statusCode: 404,
        );
      }
      // Handle rate limiting
      else if (response.statusCode == 429) {
        throw PnrServiceException(
          message: 'Too many requests. Please try again later.',
          errorType: PnrErrorType.rateLimit,
          statusCode: 429,
        );
      }
      // Handle other errors
      else {
        throw PnrServiceException(
          message: 'Server error. Please try again later.',
          errorType: PnrErrorType.serverError,
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw PnrServiceException(
        message: 'Request timed out. Please check your connection.',
        errorType: PnrErrorType.networkError,
      );
    } on http.ClientException catch (e) {
      throw PnrServiceException(
        message: 'Network error. Please check your internet connection.',
        errorType: PnrErrorType.networkError,
      );
    } on PnrServiceException {
      rethrow;
    } catch (e) {
      debugPrint('PNR Service Error: $e');
      throw PnrServiceException(
        message: 'Something went wrong. Please try again.',
        errorType: PnrErrorType.unknown,
      );
    }
  }

  /// Make HTTP request with proper headers
  Future<http.Response> _makeRequest(String pnr, String apiKey) async {
    // Use path parameter format: /getPNRStatus/{pnr}
    final uri = Uri.parse('https://$_baseUrl$_endpoint/$pnr');

    return await _client.get(
      uri,
      headers: {
        'X-RapidAPI-Key': apiKey,
        'X-RapidAPI-Host': _baseUrl,
        'Content-Type': 'application/json',
      },
    );
  }

  /// Validate PNR number (10 digits)
  bool _isValidPnr(String pnr) {
    if (pnr.length != 10) return false;
    return RegExp(r'^\d{10}$').hasMatch(pnr);
  }

  /// Get API key from environment
  String? _getApiKey() {
    // Try flutter_dotenv first
    try {
      final apiKey = dotenv.env['RAPID_API_KEY'];
      if (apiKey != null && apiKey.isNotEmpty) {
        return apiKey;
      }
    } catch (_) {}
    
    // Fallback to compile-time constant (for development only)
    const fallbackApiKey = '550fe4dba8mshefb4179293d1f6dp1a9a59jsncc655803e495';
    return fallbackApiKey.isNotEmpty ? fallbackApiKey : null;
  }

  /// Get cached PNR if not expired
  PnrModel? _getCachedPnr(String pnr) {
    final cached = _pnrCache[pnr];
    if (cached == null) return null;
    
    // Check if cache is expired
    // Note: For simplicity, we'll just return cached data
    // In production, you'd track the timestamp
    return cached;
  }

  /// Cache PNR result
  void _cachePnr(String pnr, PnrModel model) {
    _pnrCache[pnr] = model;
    
    // Limit cache size
    if (_pnrCache.length > 50) {
      _pnrCache.remove(_pnrCache.keys.first);
    }
  }

  /// Clear cache
  void clearCache() {
    _pnrCache.clear();
  }

  /// Dispose resources
  void dispose() {
    _client.close();
  }
}

/// Debouncer utility for preventing API spam
class PnrDebouncer {
  Timer? _timer;
  final Duration delay;

  PnrDebouncer({this.delay = const Duration(milliseconds: 700)});

  /// Run the action after delay, canceling previous timer
  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  /// Cancel any pending action
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  /// Check if currently debouncing
  bool get isActive => _timer?.isActive ?? false;

  /// Dispose the debouncer
  void dispose() {
    cancel();
  }
}

/// PNR Controller for UI integration
/// Handles debounce, loading state, and error management
class PnrController extends ChangeNotifier {
  final PnrService _service;
  final PnrDebouncer _debouncer;
  
  bool _isLoading = false;
  PnrModel? _lastPnr;
  PnrServiceException? _lastError;
  String _currentPnr = '';

  PnrController({
    PnrService? service,
    PnrDebouncer? debouncer,
  })  : _service = service ?? PnrService(),
        _debouncer = debouncer ?? PnrDebouncer();

  bool get isLoading => _isLoading;
  PnrModel? get lastPnr => _lastPnr;
  PnrServiceException? get lastError => _lastError;
  bool get hasError => _lastError != null;

  /// Process PNR input with debounce
  /// Call this in onChanged callback
  void onPnrChanged(String pnr) {
    _currentPnr = pnr;
    _lastError = null;
    
    // Clear error when user types
    if (hasError) {
      notifyListeners();
    }

    // Only trigger API call when PNR is 10 digits
    if (pnr.length == 10) {
      _debouncer.run(() => _fetchPnr(pnr));
    }
  }

  /// Manually trigger fetch (for button click)
  Future<void> fetchPnr(String pnr) async {
    _currentPnr = pnr;
    await _fetchPnr(pnr);
  }

  /// Internal fetch method
  Future<void> _fetchPnr(String pnr) async {
    // Don't refetch same PNR
    if (_lastPnr?.pnrNumber == pnr && !hasError) {
      return;
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final result = await _service.fetchPNR(pnr);
      _lastPnr = result;
    } on PnrServiceException catch (e) {
      _lastError = e;
      _lastPnr = null;
    } catch (e) {
      _lastError = PnrServiceException(
        message: 'Unexpected error occurred',
        errorType: PnrErrorType.unknown,
      );
      _lastPnr = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get auto-fill data for form fields
  Map<String, dynamic> getFormData() {
    if (_lastPnr == null || !_lastPnr!.isValid) {
      return {};
    }

    return {
      'source': _lastPnr!.sourceStation,
      'destination': _lastPnr!.destinationStation,
      'journeyDate': _lastPnr!.dateOfJourney,
      'trainName': _lastPnr!.trainName,
      'trainNumber': _lastPnr!.trainNumber,
      'passengerCount': _lastPnr!.passengerCount,
    };
  }

  /// Clear current PNR data
  void clear() {
    _debouncer.cancel();
    _lastPnr = null;
    _lastError = null;
    _currentPnr = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _service.dispose();
    super.dispose();
  }
}