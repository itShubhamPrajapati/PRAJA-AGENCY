import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class Station {
  final String code;
  final String name;
  final String nameLower;
  final String codeLower;
  final String searchTokens;

  Station({
    required this.code,
    required this.name,
  })  : nameLower = name.toLowerCase(),
        codeLower = code.toLowerCase(),
        searchTokens = '${name.toLowerCase()} ${code.toLowerCase()} ${name.toLowerCase().replaceAll(' ', '')}';

  factory Station.fromJson(dynamic json) {
    if (json is List && json.length >= 2) {
      return Station(
        code: json[0] as String,
        name: json[1] as String,
      );
    } else if (json is Map<String, dynamic>) {
      return Station(
        code: json['code'] as String,
        name: json['name'] as String,
      );
    }
    return Station(code: 'UNKNOWN', name: 'Unknown');
  }

  String get displayName => '$name ($code)';

  @override
  String toString() => displayName;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Station && other.code == code && other.name == name;
  }

  @override
  int get hashCode => code.hashCode ^ name.hashCode;
}

class StationSearchService {
  static List<Station> _allStations = [];
  static bool _isInitialized = false;
  static bool _isLoading = false;
  static final TrieIndex _trieIndex = TrieIndex();

  static Future<void> initialize() async {
    if (_isInitialized || _isLoading) return;
    _isLoading = true;
    await _loadStations();
    _trieIndex.build(_allStations);
    _isInitialized = true;
    _isLoading = false;
  }

  static List<Station> get allStations {
    if (_allStations.isEmpty && !_isLoading) {
      initialize();
    }
    return _allStations;
  }

  static Future<void> _loadStations() async {
    try {
      final jsonString = await rootBundle.loadString('assets/data/stations.json.json');
      final dynamic jsonData = json.decode(jsonString);
      
      if (jsonData is List) {
        for (final item in jsonData) {
          if (item is List && item.length >= 2) {
            _allStations.add(Station.fromJson(item));
          } else if (item is Map<String, dynamic>) {
            _allStations.add(Station.fromJson(item));
          }
        }
      }
      
      if (_allStations.isEmpty) {
        _allStations = _generateFallbackStations();
      }
    } catch (e) {
      debugPrint('Error loading stations: $e');
      _allStations = _generateFallbackStations();
    }
  }

  static List<Station> _generateFallbackStations() {
    final stations = <Station>[];
    stations.addAll([
      Station(code: 'MMCT', name: 'Mumbai Central'),
      Station(code: 'CSTM', name: 'Mumbai CST'),
      Station(code: 'BDTS', name: 'Mumbai Bandra Terminus'),
      Station(code: 'ADH', name: 'Mumbai Andheri'),
      Station(code: 'BVI', name: 'Mumbai Borivali'),
      Station(code: 'DR', name: 'Mumbai Dadar'),
      Station(code: 'NDLS', name: 'New Delhi'),
      Station(code: 'DEC', name: 'Delhi Cantt'),
      Station(code: 'DEE', name: 'Delhi Sarai Rohilla'),
      Station(code: 'NZM', name: 'Delhi Hazrat Nizamuddin'),
      Station(code: 'PUNE', name: 'Pune Junction'),
      Station(code: 'NGP', name: 'Nagpur'),
      Station(code: 'HYB', name: 'Hyderabad Deccan'),
      Station(code: 'SC', name: 'Secunderabad'),
      Station(code: 'SBC', name: 'Bangalore City'),
      Station(code: 'MAS', name: 'Chennai Central'),
      Station(code: 'HWH', name: 'Kolkata Howrah'),
      Station(code: 'ADI', name: 'Ahmedabad'),
      Station(code: 'JP', name: 'Jaipur'),
      Station(code: 'LKO', name: 'Lucknow'),
      Station(code: 'BPL', name: 'Bhopal'),
      Station(code: 'GKP', name: 'Gorakhpur'),
      Station(code: 'BSB', name: 'Varanasi'),
      Station(code: 'CNB', name: 'Kanpur'),
      Station(code: 'CDG', name: 'Chandigarh'),
      Station(code: 'ASR', name: 'Amritsar'),
      Station(code: 'GHY', name: 'Guwahati'),
      Station(code: 'NJP', name: 'New Jalpaiguri'),
    ]);
    return stations;
  }

  static List<Station> searchStations(String query, {int limit = 50}) {
    if (_allStations.isEmpty) {
      return _generateFallbackStations().take(limit).toList();
    }
    
    if (query.trim().isEmpty) {
      return _allStations.take(limit).toList();
    }

    final normalizedQuery = _normalizeQuery(query);
    final terms = normalizedQuery.split(' ').where((t) => t.isNotEmpty).toList();
    if (terms.isEmpty) return _allStations.take(limit).toList();

    final startTime = DateTime.now();
    
    final trieResults = _trieIndex.search(terms.first, maxResults: 500);
    final candidateSet = <String>{};
    for (final s in trieResults) {
      candidateSet.add(s.code);
    }
    
    final candidates = _allStations.where((s) => candidateSet.contains(s.code)).toList();

    final results = <StationWithScore>[];
    for (final station in candidates) {
      final score = _calculateScore(station, terms);
      if (score > 0) {
        results.add(StationWithScore(station: station, score: score));
      }
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    
    final result = results.take(limit).map((s) => s.station).toList();
    
    if (DateTime.now().difference(startTime).inMilliseconds > 50) {
      debugPrint('Search took ${DateTime.now().difference(startTime).inMilliseconds}ms for query: $query');
    }
    
    return result;
  }

  static String _normalizeQuery(String query) {
    return query.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').trim();
  }

  static int _calculateScore(Station station, List<String> terms) {
    int score = 0;
    final nameTokens = station.nameLower.split(' ').where((t) => t.isNotEmpty).toList();
    final codeTokens = station.codeLower.split(' ').where((t) => t.isNotEmpty).toList();

    for (final term in terms) {
      bool matched = false;

      if (station.codeLower == term) {
        score += 1000;
        matched = true;
      } else if (station.nameLower == term) {
        score += 800;
        matched = true;
      } else if (station.codeLower.startsWith(term)) {
        score += 500;
        matched = true;
      } else if (station.nameLower.startsWith(term)) {
        score += 400;
        matched = true;
      } else if (station.codeLower.contains(term)) {
        score += 200;
        matched = true;
      } else if (station.nameLower.contains(term)) {
        score += 100;
        matched = true;
      } else {
        for (final token in nameTokens) {
          if (token.startsWith(term) || _fuzzyMatch(token, term)) {
            score += 50;
            matched = true;
            break;
          }
        }
        if (!matched) {
          for (final token in codeTokens) {
            if (token.startsWith(term) || _fuzzyMatch(token, term)) {
              score += 75;
              matched = true;
              break;
            }
          }
        }
      }

      if (!matched) return 0;
    }

    return score;
  }

  static bool _fuzzyMatch(String text, String query, {int maxDistance = 2}) {
    if (query.length <= 3) return _levenshteinDistance(text, query) <= 1;
    return _levenshteinDistance(text, query) <= maxDistance;
  }

  static int _levenshteinDistance(String s1, String s2) {
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    final List<int> prev = List<int>.generate(s2.length + 1, (i) => i);
    final List<int> curr = List.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      curr[0] = i + 1;
      for (int j = 0; j < s2.length; j++) {
        final cost = s1[i] == s2[j] ? 0 : 1;
        curr[j + 1] = [curr[j] + 1, prev[j + 1] + 1, prev[j] + cost].reduce((a, b) => a < b ? a : b);
      }
      prev.setAll(0, curr);
    }

    return prev[s2.length];
  }
}

class StationWithScore {
  final Station station;
  final int score;
  StationWithScore({required this.station, required this.score});
}

class TrieIndex {
  final Map<String, Set<String>> _prefixToCodes = {};
  final Map<String, List<String>> _codeByPrefix = {};

  void build(List<Station> stations) {
    for (final station in stations) {
      final code = station.codeLower;
      final name = station.nameLower;
      final nameNoSpace = name.replaceAll(' ', '');

      for (int i = 1; i <= code.length; i++) {
        final prefix = code.substring(0, i);
        _prefixToCodes.putIfAbsent(prefix, () => {}).add(station.code);
        _codeByPrefix.putIfAbsent(prefix, () => []).add(station.code);
      }

      for (int i = 1; i <= nameNoSpace.length && i <= 10; i++) {
        final prefix = nameNoSpace.substring(0, i);
        _prefixToCodes.putIfAbsent(prefix, () => {}).add(station.code);
        _codeByPrefix.putIfAbsent(prefix, () => []).add(station.code);
      }

      for (int i = 1; i <= name.length && i <= 6; i++) {
        final prefix = name.substring(0, i);
        _prefixToCodes.putIfAbsent(prefix, () => {}).add(station.code);
        _codeByPrefix.putIfAbsent(prefix, () => []).add(station.code);
      }
    }
  }

  List<Station> search(String query, {int maxResults = 500}) {
    final normalizedQuery = query.toLowerCase().replaceAll(RegExp(r'[^\w]'), '');
    if (normalizedQuery.isEmpty) return [];

    final resultCodes = <String, int>{};
    
    for (int i = 1; i <= normalizedQuery.length; i++) {
      final prefix = normalizedQuery.substring(0, i);
      final codes = _prefixToCodes[prefix];
      if (codes != null) {
        final weight = normalizedQuery.length - i + 1;
        for (final code in codes) {
          resultCodes[code] = (resultCodes[code] ?? 0) + weight;
        }
      }
    }

    final sortedCodes = resultCodes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final results = <Station>[];
    for (var i = 0; i < sortedCodes.length && i < maxResults; i++) {
      final code = sortedCodes[i].key;
      final station = StationSearchService.allStations.where((s) => s.code == code).firstOrNull;
      if (station != null) results.add(station);
    }

    return results;
  }
}

class StationSearchProvider extends ChangeNotifier {
  List<Station> _stations = [];
  List<Station> _filteredStations = [];
  bool _isLoading = false;
  Timer? _debounceTimer;

  List<Station> get stations => _filteredStations;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    if (_stations.isNotEmpty) return;
    _isLoading = true;
    notifyListeners();

    await StationSearchService.initialize();
    _stations = StationSearchService.allStations;
    _filteredStations = _stations.take(50).toList();
    _isLoading = false;
    notifyListeners();
  }

  void search(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _performSearch(query);
    });
  }

  void _performSearch(String query) {
    if (query.isEmpty) {
      _filteredStations = _stations.take(50).toList();
    } else {
      _filteredStations = StationSearchService.searchStations(query, limit: 100);
    }
    notifyListeners();
  }

  void clearSearch() {
    _debounceTimer?.cancel();
    _filteredStations = _stations.take(50).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}