import 'package:encrypt/encrypt.dart' as encrypt;

class EncryptionService {
  static final EncryptionService _instance = EncryptionService._internal();
  factory EncryptionService() => _instance;
  EncryptionService._internal();

  static const String _secureKey = 'PrajaAgencySecureKey2026Admin123';

  late final encrypt.Encrypter _encrypter;
  bool _isInitialized = false;

  void _ensureInitialized() {
    if (_isInitialized) return;
    final key = encrypt.Key.fromUtf8(_secureKey);
    _encrypter = encrypt.Encrypter(encrypt.AES(key, mode: encrypt.AESMode.cbc));
    _isInitialized = true;
  }

  String encryptData(String? plainText) {
    if (plainText == null || plainText.isEmpty) return '';
    _ensureInitialized();
    final iv = encrypt.IV.fromLength(16);
    final encrypted = _encrypter.encrypt(plainText, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  String decryptData(String? encryptedText) {
    if (encryptedText == null ||
        encryptedText.isEmpty ||
        !encryptedText.contains(':'))
      return encryptedText ?? '';
    _ensureInitialized();
    try {
      final parts = encryptedText.split(':');
      final iv = encrypt.IV.fromBase64(parts[0]);
      final encrypted = encrypt.Encrypted.fromBase64(parts[1]);
      return _encrypter.decrypt(encrypted, iv: iv);
    } catch (e) {
      return 'Decryption Error';
    }
  }

  Map<String, dynamic> encryptCustomerData(Map<String, dynamic> data) {
    final encrypted = Map<String, dynamic>.from(data);
    if (encrypted['phoneNumber'] != null) {
      encrypted['phoneNumber'] = encryptData(
        encrypted['phoneNumber'].toString(),
      );
    }
    if (encrypted['aadharNumber'] != null) {
      encrypted['aadharNumber'] = encryptData(
        encrypted['aadharNumber'].toString(),
      );
    }
    if (encrypted['email'] != null) {
      encrypted['email'] = encryptData(encrypted['email'].toString());
    }
    return encrypted;
  }

  Map<String, dynamic> decryptCustomerData(Map<String, dynamic> data) {
    final decrypted = Map<String, dynamic>.from(data);
    if (decrypted['phoneNumber'] != null &&
        decrypted['phoneNumber'].toString().isNotEmpty) {
      decrypted['phoneNumber'] = decryptData(
        decrypted['phoneNumber'].toString(),
      );
    }
    if (decrypted['aadharNumber'] != null &&
        decrypted['aadharNumber'].toString().isNotEmpty) {
      decrypted['aadharNumber'] = decryptData(
        decrypted['aadharNumber'].toString(),
      );
    }
    if (decrypted['email'] != null &&
        decrypted['email'].toString().isNotEmpty) {
      decrypted['email'] = decryptData(decrypted['email'].toString());
    }
    return decrypted;
  }

  Map<String, dynamic> encryptTicketData(Map<String, dynamic> data) {
    final encrypted = Map<String, dynamic>.from(data);
    if (encrypted['pnrNumber'] != null) {
      encrypted['pnrNumber'] = encryptData(encrypted['pnrNumber'].toString());
    }
    if (encrypted['bookingId'] != null) {
      encrypted['bookingId'] = encryptData(encrypted['bookingId'].toString());
    }
    if (encrypted['customerName'] != null) {
      encrypted['customerName'] = encryptData(
        encrypted['customerName'].toString(),
      );
    }
    if (encrypted['contactNumber'] != null) {
      encrypted['contactNumber'] = encryptData(
        encrypted['contactNumber'].toString(),
      );
    }
    return encrypted;
  }

  Map<String, dynamic> decryptTicketData(Map<String, dynamic> data) {
    final decrypted = Map<String, dynamic>.from(data);
    if (decrypted['pnrNumber'] != null &&
        decrypted['pnrNumber'].toString().isNotEmpty) {
      decrypted['pnrNumber'] = decryptData(decrypted['pnrNumber'].toString());
    }
    if (decrypted['bookingId'] != null &&
        decrypted['bookingId'].toString().isNotEmpty) {
      decrypted['bookingId'] = decryptData(decrypted['bookingId'].toString());
    }
    if (decrypted['customerName'] != null &&
        decrypted['customerName'].toString().isNotEmpty) {
      decrypted['customerName'] = decryptData(
        decrypted['customerName'].toString(),
      );
    }
    if (decrypted['contactNumber'] != null &&
        decrypted['contactNumber'].toString().isNotEmpty) {
      decrypted['contactNumber'] = decryptData(
        decrypted['contactNumber'].toString(),
      );
    }
    return decrypted;
  }

  Map<String, dynamic> encryptWalletTransactionData(Map<String, dynamic> data) {
    final encrypted = Map<String, dynamic>.from(data);
    if (encrypted['reference'] != null) {
      encrypted['reference'] = encryptData(encrypted['reference'].toString());
    }
    if (encrypted['description'] != null) {
      encrypted['description'] = encryptData(
        encrypted['description'].toString(),
      );
    }
    return encrypted;
  }

  Map<String, dynamic> decryptWalletTransactionData(Map<String, dynamic> data) {
    final decrypted = Map<String, dynamic>.from(data);
    if (decrypted['reference'] != null &&
        decrypted['reference'].toString().isNotEmpty) {
      decrypted['reference'] = decryptData(decrypted['reference'].toString());
    }
    if (decrypted['description'] != null &&
        decrypted['description'].toString().isNotEmpty) {
      decrypted['description'] = decryptData(
        decrypted['description'].toString(),
      );
    }
    return decrypted;
  }

  Map<String, dynamic> encryptPaymentData(Map<String, dynamic> data) {
    final encrypted = Map<String, dynamic>.from(data);
    if (encrypted['notes'] != null) {
      encrypted['notes'] = encryptData(encrypted['notes'].toString());
    }
    return encrypted;
  }

  Map<String, dynamic> decryptPaymentData(Map<String, dynamic> data) {
    final decrypted = Map<String, dynamic>.from(data);
    if (decrypted['notes'] != null &&
        decrypted['notes'].toString().isNotEmpty) {
      decrypted['notes'] = decryptData(decrypted['notes'].toString());
    }
    return decrypted;
  }
}
