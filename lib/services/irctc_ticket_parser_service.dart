import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'irctc_ticket_model.dart';

/// OCR Parser Service for IRCTC Tickets
/// Uses Google ML Kit for text recognition and regex for data extraction
/// 
/// Features:
/// - On-device OCR (no network required)
/// - Fail-safe parsing (individual field failures don't crash app)
/// - Regex-based extraction for IRCTC-specific patterns
/// - Comprehensive error handling
class IrctcTicketParserService {
  // Singleton pattern
  static IrctcTicketParserService? _instance;
  static IrctcTicketParserService get instance => 
      _instance ??= IrctcTicketParserService._();
  
  IrctcTicketParserService._();
  
  // ML Kit text recognizer
  TextRecognizer? _textRecognizer;
  
  /// Initialize the text recognizer
  /// Call this once during app startup
  Future<void> initialize() async {
    _textRecognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
  }
  
  /// Dispose resources
  void dispose() {
    _textRecognizer?.close();
    _textRecognizer = null;
  }
  
  /// Parse ticket from image file
  /// Returns IrctcTicketModel with extracted data
  /// All fields are nullable - if extraction fails, field remains null
  Future<IrctcTicketModel> parseTicketFromImage(String imagePath) async {
    // Initialize if not done
    if (_textRecognizer == null) {
      await initialize();
    }
    
    try {
      // Validate file exists
      final file = File(imagePath);
      if (!await file.exists()) {
        debugPrint('[OCR] File not found: $imagePath');
        return IrctcTicketModel();
      }
      
      // Perform OCR
      debugPrint('[OCR] Starting recognition for: $imagePath');
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizedText = await _textRecognizer!.processImage(inputImage);
      
      // Get raw text
      final String rawText = recognizedText.text;
      debugPrint('[OCR] Raw text length: ${rawText.length} chars');
      
      if (rawText.isEmpty) {
        debugPrint('[OCR] No text detected in image');
        return IrctcTicketModel();
      }
      
      // Extract all fields with fail-safe handling
      return _parseTicketData(rawText);
      
    } catch (e, stackTrace) {
      debugPrint('[OCR] Error during parsing: $e');
      debugPrint('[OCR] Stack trace: $stackTrace');
      return IrctcTicketModel();
    }
  }
  
  /// Parse extracted text into ticket model
  /// Each field extraction is wrapped in try-catch for fail-safe operation
  IrctcTicketModel _parseTicketData(String rawText) {
    IrctcTicketModel result = IrctcTicketModel(rawText: rawText);
    
    try {
      // 1. Extract PNR Number - exactly 10 digits
      // Pattern: word boundary + 10 digits + word boundary
      // Example: "PNR No. 1234567890" or just "1234567890"
      result = result.copyWith(
        pnrNumber: _extractPnrNumber(rawText),
      );
    } catch (e) {
      debugPrint('[OCR] PNR extraction failed: $e');
    }
    
    try {
      // 2. Extract Travel Date
      // IRCTC format: dd-MMM-yyyy (e.g., 27-May-2026)
      result = result.copyWith(
        travelDate: _extractTravelDate(rawText),
      );
    } catch (e) {
      debugPrint('[OCR] Date extraction failed: $e');
    }
    
    try {
      // 3. Extract Travel Time
      // 24-hour format: HH:mm (e.g., 16:20)
      result = result.copyWith(
        travelTime: _extractTravelTime(rawText),
      );
    } catch (e) {
      debugPrint('[OCR] Time extraction failed: $e');
    }
    
    try {
      // 4. Extract Stations (From and To)
      final stations = _extractStations(rawText);
      result = result.copyWith(
        fromStation: stations['from'],
        toStation: stations['to'],
      );
    } catch (e) {
      debugPrint('[OCR] Station extraction failed: $e');
    }
    
    try {
      // 5. Extract Ticket Class
      // Keywords: SLEEPER (SL), 3A, 2A, 1A, CC, EC
      result = result.copyWith(
        ticketClass: _extractTicketClass(rawText),
      );
    } catch (e) {
      debugPrint('[OCR] Class extraction failed: $e');
    }
    
    try {
      // 6. Extract Ticket Status
      // Under "Passenger Details": CNF, RAC, WL
      result = result.copyWith(
        ticketStatus: _extractTicketStatus(rawText),
      );
    } catch (e) {
      debugPrint('[OCR] Status extraction failed: $e');
    }
    
    try {
      // 7. Extract Total Fare
      // "Total Fare" keyword or ₹ symbol + number with decimals
      result = result.copyWith(
        totalFare: _extractTotalFare(rawText),
      );
    } catch (e) {
      debugPrint('[OCR] Fare extraction failed: $e');
    }
    
    debugPrint('[OCR] Parsing complete. Result: ${result.summary}');
    return result;
  }
  
  // ==========================================================================
  // REGEX EXTRACTION METHODS
  // ==========================================================================
  
  /// Extract PNR Number - exactly 10 digits
  /// Regex: \b\d{10}\b
  /// Looks for standalone 10-digit numbers (PNR format)
  String? _extractPnrNumber(String text) {
    // Pattern: word boundary, exactly 10 digits, word boundary
    final regex = RegExp(r'\b(\d{10})\b');
    final match = regex.firstMatch(text);
    
    if (match != null) {
      return match.group(1);
    }
    
    // Fallback: Look for "PNR" followed by number
    final pnrRegex = RegExp(r'PNR[:\s]*(\d{10})', caseSensitive: false);
    final pnrMatch = pnrRegex.firstMatch(text);
    return pnrMatch?.group(1);
  }
  
  /// Extract Travel Date
  /// IRCTC format: dd-MMM-yyyy (e.g., 27-May-2026)
  /// Regex: \d{1,2}-[A-Za-z]{3}-\d{4}
  DateTime? _extractTravelDate(String text) {
    // Pattern: day-month-year (e.g., 27-May-2026)
    final regex = RegExp(r'(\d{1,2})-([A-Za-z]{3})-(\d{4})');
    final match = regex.firstMatch(text);
    
    if (match != null) {
      try {
        final day = int.parse(match.group(1)!);
        final monthStr = match.group(2)!;
        final year = int.parse(match.group(3)!);
        
        // Convert month string to month number
        final month = _monthStringToNumber(monthStr);
        if (month == null) return null;
        
        return DateTime(year, month, day);
      } catch (e) {
        debugPrint('[OCR] Date parse error: $e');
        return null;
      }
    }
    return null;
  }
  
  /// Convert month string to number
  int? _monthStringToNumber(String monthStr) {
    final months = {
      'jan': 1, 'january': 1,
      'feb': 2, 'february': 2,
      'mar': 3, 'march': 3,
      'apr': 4, 'april': 4,
      'may': 5,
      'jun': 6, 'june': 6,
      'jul': 7, 'july': 7,
      'aug': 8, 'august': 8,
      'sep': 9, 'sept': 9, 'september': 9,
      'oct': 10, 'october': 10,
      'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };
    return months[monthStr.toLowerCase()];
  }
  
  /// Extract Travel Time
  /// 24-hour format: HH:mm (e.g., 16:20)
  /// Regex: \d{1,2}:\d{2}
  String? _extractTravelTime(String text) {
    // Look for time pattern - typically after "Dep" or "Departure"
    // or standalone HH:MM pattern
    final timeRegex = RegExp(r'(?:Dep(?:arture)?[:\s]*)?(\d{1,2}:\d{2})(?:\s*(?:hrs?|AM|PM))?', 
        caseSensitive: false);
    final match = timeRegex.firstMatch(text);
    
    if (match != null) {
      return match.group(1);
    }
    
    // Fallback: just find any HH:MM pattern
    final simpleTimeRegex = RegExp(r'\b(\d{1,2}:\d{2})\b');
    final simpleMatch = simpleTimeRegex.firstMatch(text);
    return simpleMatch?.group(1);
  }
  
  /// Extract Stations
  /// Station names typically end with code in brackets
  /// Example: "LUCKNOW NE (LJN)" or "NEW DELHI (NDLS)"
  Map<String, String?> _extractStations(String text) {
    Map<String, String?> stations = {'from': null, 'to': null};
    
    // Pattern: Station name followed by code in parentheses
    // Example: "LUCKNOW NE (LJN)" or "NEW DELHI (NDLS)"
    final stationRegex = RegExp(
      r'([A-Za-z\s]+(?:\s+[A-Za-z]+)*)\s*\(([A-Z]{2,4})\)',
      multiLine: true
    );
    
    final matches = stationRegex.allMatches(text).toList();
    
    // First match is usually "From" station
    // Last match is usually "To" station
    if (matches.isNotEmpty) {
      // Clean up station names (remove extra whitespace)
      stations['from'] = matches.first.group(1)?.trim();
      
      if (matches.length > 1) {
        stations['to'] = matches.last.group(1)?.trim();
      }
    }
    
    // Fallback: Look for "From" and "To" keywords
    if (stations['from'] == null) {
      final fromRegex = RegExp(r'From[:\s]*([A-Za-z\s]+(?:\s*\([A-Z]{2,4}\))?)', 
          caseSensitive: false);
      final fromMatch = fromRegex.firstMatch(text);
      stations['from'] = fromMatch?.group(1)?.trim();
    }
    
    if (stations['to'] == null) {
      final toRegex = RegExp(r'To[:\s]*([A-Za-z\s]+(?:\s*\([A-Z]{2,4}\))?)', 
          caseSensitive: false);
      final toMatch = toRegex.firstMatch(text);
      stations['to'] = toMatch?.group(1)?.trim();
    }
    
    return stations;
  }
  
  /// Extract Ticket Class
  /// Keywords: SLEEPER (SL), 3A, 2A, 1A, CC (Chair Car), EC (Executive Chair)
  String? _extractTicketClass(String text) {
    // Try different patterns
    
    // Pattern 1: "SLEEPER CLASS (SL)" or "SLEEPER (SL)"
    final sleeperRegex = RegExp(r'SLEEPER(?:\s*CLASS)?\s*\(SL\)', caseSensitive: false);
    if (sleeperRegex.hasMatch(text)) {
      return 'Sleeper (SL)';
    }
    
    // Pattern 2: "3A" or "3 AC" or "3-TIER AC"
    final threeACRegex = RegExp(r'\b3\s*A\b|\b3[-\s]?TIER\s*AC\b', caseSensitive: false);
    if (threeACRegex.hasMatch(text)) {
      return '3A';
    }
    
    // Pattern 3: "2A" or "2 AC" or "2-TIER AC"
    final twoACRegex = RegExp(r'\b2\s*A\b|\b2[-\s]?TIER\s*AC\b', caseSensitive: false);
    if (twoACRegex.hasMatch(text)) {
      return '2A';
    }
    
    // Pattern 4: "1A" or "1 AC" or "First AC"
    final oneACRegex = RegExp(r'\b1\s*A\b|\bFIRST\s*AC\b', caseSensitive: false);
    if (oneACRegex.hasMatch(text)) {
      return '1A';
    }
    
    // Pattern 5: "CC" for Chair Car
    final ccRegex = RegExp(r'\bCC\b|\bCHAIR\s*CAR\b', caseSensitive: false);
    if (ccRegex.hasMatch(text)) {
      return 'CC';
    }
    
    // Pattern 6: "EC" for Executive Chair
    final ecRegex = RegExp(r'\bEC\b|\bEXECUTIVE\s*CHAIR\b', caseSensitive: false);
    if (ecRegex.hasMatch(text)) {
      return 'EC';
    }
    
    return null;
  }
  
  /// Extract Ticket Status
  /// Under "Passenger Details": CNF (Confirmed), RAC, WL (Waitlist)
  String? _extractTicketStatus(String text) {
    // Look in "Passenger Details" section or general search
    
    // Pattern: CNF (Confirmed) - usually with berth info
    final cnfRegex = RegExp(r'\bCNF\b', caseSensitive: false);
    if (cnfRegex.hasMatch(text)) {
      return 'CNF';
    }
    
    // Pattern: RAC (Reserved Against Cancellation)
    final racRegex = RegExp(r'\bRAC\b', caseSensitive: false);
    if (racRegex.hasMatch(text)) {
      return 'RAC';
    }
    
    // Pattern: WL (Waitlist) - could be RLWL, PQWL, etc.
    final wlRegex = RegExp(r'\b(WL|RLWL|PQWL|GNWL|TQWL)\b', caseSensitive: false);
    final wlMatch = wlRegex.firstMatch(text);
    if (wlMatch != null) {
      return wlMatch.group(1);
    }
    
    // Pattern: CANCELLED
    final cancelledRegex = RegExp(r'\bCANCELLED?\b', caseSensitive: false);
    if (cancelledRegex.hasMatch(text)) {
      return 'CANCELLED';
    }
    
    return null;
  }
  
  /// Extract Total Fare
  /// "Total Fare" keyword or ₹ symbol followed by number with decimals
  double? _extractTotalFare(String text) {
    // Pattern 1: "Total Fare" followed by amount
    final totalFareRegex = RegExp(
      r'Total\s*Fare[:\s]*₹?\s*([\d,]+\.?\d*)',
      caseSensitive: false
    );
    final match1 = totalFareRegex.firstMatch(text);
    if (match1 != null) {
      final amountStr = match1.group(1)?.replaceAll(',', '');
      return double.tryParse(amountStr ?? '');
    }
    
    // Pattern 2: Just ₹ followed by number (fallback)
    // Be careful not to catch phone numbers
    final inrRegex = RegExp(r'₹\s*([\d,]+\.\d{2})');
    final match2 = inrRegex.firstMatch(text);
    if (match2 != null) {
      final amountStr = match2.group(1)?.replaceAll(',', '');
      return double.tryParse(amountStr ?? '');
    }
    
    return null;
  }
  
  /// Parse from camera bytes (for live camera scanning)
  /// Simplified - processes a temporary file approach
  Future<IrctcTicketModel> parseTicketFromBytes(List<int> bytes) async {
    // Note: For camera input, prefer using image files
    // This is a placeholder - actual implementation depends on camera API
    debugPrint('[OCR] Bytes parsing not fully implemented - use file path instead');
    return IrctcTicketModel();
  }
}