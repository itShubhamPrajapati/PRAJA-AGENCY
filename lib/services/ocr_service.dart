import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Result class for parsed ticket data
class TicketParseResult {
  final String? pnrNumber;
  final String? trainNumber;
  final DateTime? travelDate;
  final String? passengerName;
  final String? fromStation;
  final String? toStation;
  final String? rawText;
  final bool success;
  final String? errorMessage;

  TicketParseResult({
    this.pnrNumber,
    this.trainNumber,
    this.travelDate,
    this.passengerName,
    this.fromStation,
    this.toStation,
    this.rawText,
    this.success = true,
    this.errorMessage,
  });

  factory TicketParseResult.error(String message) {
    return TicketParseResult(success: false, errorMessage: message);
  }
}

/// OCR Service for extracting ticket information from images
/// Uses Google ML Kit Text Recognition to parse IRCTC ticket data
class OcrService {
  static OcrService? _instance;
  static OcrService get instance => _instance ??= OcrService._();
  
  OcrService._();
  
  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Pick image from camera or gallery and parse ticket
  Future<TicketParseResult> scanTicket({ImageSource? source}) async {
    try {
      // Let user choose source if not specified
      final ImagePicker picker = ImagePicker();
      XFile? image;

      if (source != null) {
        image = await picker.pickImage(source: source, imageQuality: 85);
      } else {
        // Show option to choose camera or gallery
        image = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          preferredCameraDevice: CameraDevice.rear,
        );
        
        // If camera failed, try gallery
        if (image == null) {
          image = await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          );
        }
      }

      if (image == null) {
        return TicketParseResult.error('No image selected');
      }

      return await parseTicketImage(image.path);
    } catch (e) {
      return TicketParseResult.error('Error scanning ticket: $e');
    }
  }

  /// Parse ticket image and extract relevant information
  Future<TicketParseResult> parseTicketImage(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      
      final String rawText = recognizedText.text;
      
      if (rawText.isEmpty) {
        return TicketParseResult.error('No text found in image');
      }

      // Extract PNR (10 digit number usually at the top)
      String? pnrNumber = _extractPnr(rawText);
      
      // Extract Train Number
      String? trainNumber = _extractTrainNumber(rawText);
      
      // Extract Travel Date
      DateTime? travelDate = _extractDate(rawText);
      
      // Extract Passenger Name
      String? passengerName = _extractPassengerName(rawText);
      
      // Extract Stations
      var stations = _extractStations(rawText);

      return TicketParseResult(
        pnrNumber: pnrNumber,
        trainNumber: trainNumber,
        travelDate: travelDate,
        passengerName: passengerName,
        fromStation: stations.$1,
        toStation: stations.$2,
        rawText: rawText,
      );
    } catch (e) {
      return TicketParseResult.error('Error parsing ticket: $e');
    }
  }

  /// Extract PNR number from text (10 digit number)
  String? _extractPnr(String text) {
    // PNR is usually 10 digits, often labeled as "PNR:"
    final pnrPattern = RegExp(r'PNR[:\s]+(\d{10})', caseSensitive: false);
    final match = pnrPattern.firstMatch(text);
    if (match != null) {
      return match.group(1);
    }
    
    // Fallback: Look for any 10-digit number in the text
    final digitPattern = RegExp(r'\b(\d{10})\b');
    final digitMatch = digitPattern.firstMatch(text);
    return digitMatch?.group(1);
  }

  /// Extract Train Number from text
  String? _extractTrainNumber(String text) {
    // Train number is usually 5 digits
    final trainPattern = RegExp(r'Train[:\s]+(\d{5})', caseSensitive: false);
    final match = trainPattern.firstMatch(text);
    if (match != null) {
      return match.group(1);
    }
    
    // Fallback: Look for 5-digit number after "Train No"
    final noPattern = RegExp(r'Train\s+No\.?\s*[:\-]?\s*(\d{5})', caseSensitive: false);
    final noMatch = noPattern.firstMatch(text);
    return noMatch?.group(1);
  }

  /// Extract travel date from text
  DateTime? _extractDate(String text) {
    // Try multiple date formats
    final datePatterns = [
      // DD-MM-YYYY or DD/MM/YYYY
      RegExp(r'(\d{2})[/\-](\d{2})[/\-](\d{4})'),
      // DD MMM YYYY
      RegExp(r'(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+(\d{4})', caseSensitive: false),
      // DD MMMM YYYY
      RegExp(r'(\d{1,2})\s+(January|February|March|April|May|June|July|August|September|October|November|December)\s+(\d{4})', caseSensitive: false),
    ];

    final months = {
      'jan': 1, 'january': 1,
      'feb': 2, 'february': 2,
      'mar': 3, 'march': 3,
      'apr': 4, 'april': 4,
      'may': 5,
      'jun': 6, 'june': 6,
      'jul': 7, 'july': 7,
      'aug': 8, 'august': 8,
      'sep': 9, 'september': 9,
      'oct': 10, 'october': 10,
      'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };

    // Try DD-MM-YYYY format
    for (final pattern in datePatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        try {
          if (match.groupCount >= 3) {
            int day, month, year;
            
            if (pattern.pattern.contains('Jan|Feb|Mar')) {
              // Month name format
              day = int.parse(match.group(1)!);
              month = months[match.group(2)!.toLowerCase().substring(0, 3)] ?? 1;
              year = int.parse(match.group(3)!);
            } else {
              // DD-MM-YYYY format
              day = int.parse(match.group(1)!);
              month = int.parse(match.group(2)!);
              year = int.parse(match.group(3)!);
            }
            
            if (day >= 1 && day <= 31 && month >= 1 && month <= 12 && year >= 2020) {
              return DateTime(year, month, day);
            }
          }
        } catch (e) {
          continue;
        }
      }
    }
    
    return null;
  }

  /// Extract passenger name from text
  String? _extractPassengerName(String text) {
    // Look for "Passenger Name:" or "Name:" pattern
    final namePattern = RegExp(r'Name[:\s]+([A-Za-z\s]+?)(?:\n|$)', caseSensitive: false);
    final match = namePattern.firstMatch(text);
    if (match != null) {
      return match.group(1)?.trim();
    }
    
    return null;
  }

  /// Extract from and to stations from text
  (String?, String?) _extractStations(String text) {
    String? from;
    String? to;
    
    // Look for "From:" and "To:" patterns
    final fromPattern = RegExp(r'From[:\s]+([A-Za-z\s]+?)(?:\n|To|$)', caseSensitive: false);
    final toPattern = RegExp(r'To[:\s]+([A-Za-z\s]+?)(?:\n|$)', caseSensitive: false);
    
    final fromMatch = fromPattern.firstMatch(text);
    final toMatch = toPattern.firstMatch(text);
    
    if (fromMatch != null) {
      from = fromMatch.group(1)?.trim();
    }
    if (toMatch != null) {
      to = toMatch.group(1)?.trim();
    }
    
    // Alternative: Look for station codes (3 uppercase letters)
    if (from == null || to == null) {
      final stationCodes = RegExp(r'\b([A-Z]{3})\b').allMatches(text).toList();
      if (stationCodes.length >= 2) {
        from ??= stationCodes[0].group(1);
        to ??= stationCodes[1].group(1);
      }
    }
    
    return (from, to);
  }

  /// Dispose the text recognizer
  void dispose() {
    _textRecognizer.close();
  }
}
