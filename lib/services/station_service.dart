import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/station.dart';

/// Service to load and search stations from JSON
/// Provides caching and error handling for robust performance
class StationService {
  static StationService? _instance;
  static StationService get instance => _instance ??= StationService._();
  
  StationService._();

  List<Station> _stations = [];
  bool _isLoaded = false;
  bool _isLoading = false;
  String? _errorMessage;

  /// Get all stations (cached in memory)
  List<Station> get stations => _stations;

  /// Check if stations are currently loading
  bool get isLoading => _isLoading;

  /// Get error message if loading failed
  String? get errorMessage => _errorMessage;

  /// Check if stations are loaded successfully
  bool get isLoaded => _isLoaded && _stations.isNotEmpty;

  /// Load stations from assets JSON file with proper error handling
  Future<bool> loadStations() async {
    // Return immediately if already loaded
    if (_isLoaded && _stations.isNotEmpty) return true;
    
    // Prevent duplicate loading
    if (_isLoading) return false;
    
    _isLoading = true;
    _errorMessage = null;
    
    try {
      // Load the JSON file from assets
      final jsonString = await rootBundle.loadString('assets/data/stations.json.json');
      
      // Handle empty file
      if (jsonString.trim().isEmpty) {
        _errorMessage = 'Stations data file is empty';
        _isLoading = false;
        return false;
      }
      
      // Parse JSON
      final dynamic jsonData = json.decode(jsonString);
      
      // Validate data structure
      if (jsonData is! List) {
        _errorMessage = 'Invalid stations data format';
        _isLoading = false;
        return false;
      }
      
      // Parse each station with null safety
      final List<Station> parsedStations = [];
      for (final item in jsonData) {
        if (item is List && item.length >= 2) {
          try {
            parsedStations.add(Station.fromJson(item));
          } catch (e) {
            // Skip malformed entries
            continue;
          }
        }
      }
      
      // Check if we got any valid stations
      if (parsedStations.isEmpty) {
        _errorMessage = 'No valid stations found in data file';
        _isLoading = false;
        return false;
      }
      
      _stations = parsedStations;
      _isLoaded = true;
      _isLoading = false;
      
      // Sort by name for better UX
      _stations.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      
      return true;
    } on FormatException catch (e) {
      _errorMessage = 'Invalid JSON format in stations file: ${e.message}';
      _isLoading = false;
      return false;
    } on Exception catch (e) {
      if (e.toString().contains('FlutterError')) {
        _errorMessage = 'Could not load stations file';
      } else {
        _errorMessage = 'Error loading stations: $e';
      }
      _isLoading = false;
      return false;
    }
  }

  /// Search stations by query (name or code)
  /// Case insensitive search with debounce support
  List<Station> searchStations(String query, {int limit = 10}) {
    // Return empty list if not loaded
    if (!_isLoaded || _stations.isEmpty) {
      return [];
    }

    if (query.isEmpty) {
      return _stations.take(limit).toList();
    }

    final lowerQuery = query.toLowerCase();
    
    return _stations.where((station) {
      return station.name.toLowerCase().contains(lowerQuery) ||
             station.code.toLowerCase().contains(lowerQuery);
    }).take(limit).toList();
  }

  /// Get station by exact code
  Station? getStationByCode(String code) {
    if (!_isLoaded || _stations.isEmpty) return null;
    
    try {
      return _stations.firstWhere((s) => s.code.toLowerCase() == code.toLowerCase());
    } catch (e) {
      return null;
    }
  }

  /// Get station by name (partial match)
  Station? getStationByName(String name) {
    if (!_isLoaded || _stations.isEmpty) return null;
    
    try {
      final lowerName = name.toLowerCase();
      return _stations.firstWhere(
        (s) => s.name.toLowerCase().contains(lowerName) || 
               s.name.toLowerCase() == lowerName
      );
    } catch (e) {
      return null;
    }
  }

  /// Clear cached data (useful for testing or refresh)
  void clearCache() {
    _stations = [];
    _isLoaded = false;
    _errorMessage = null;
  }
}
