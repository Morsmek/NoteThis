import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

class EncryptionService {
  static const int _pbkdf2Iterations = 100000;
  static const int _saltLength = 32;
  static const int _keyLength = 32;

  /// Generate random salt
  static Uint8List generateSalt() {
    final random = enc.SecureRandom(_saltLength);
    return random.bytes;
  }

  /// Generate random encryption key
  static Uint8List generateKey() {
    final random = enc.SecureRandom(_keyLength);
    return random.bytes;
  }

  /// Derive key from password using PBKDF2-SHA256
  static Uint8List deriveKey(String password, Uint8List salt) {
    final passwordBytes = utf8.encode(password);
    // PBKDF2 using HMAC-SHA256
    var block = Uint8List(_keyLength);
    var u = _hmacSha256(passwordBytes, [...salt, 0, 0, 0, 1]);
    for (var i = 0; i < u.length && i < _keyLength; i++) {
      block[i] = u[i];
    }
    for (var iter = 1; iter < _pbkdf2Iterations; iter++) {
      u = _hmacSha256(passwordBytes, u);
      for (var i = 0; i < u.length && i < _keyLength; i++) {
        block[i] ^= u[i];
      }
    }
    return block;
  }

  static Uint8List _hmacSha256(List<int> key, List<int> data) {
    final hmac = Hmac(sha256, key);
    return Uint8List.fromList(hmac.convert(data).bytes);
  }

  /// Encrypt a string, returns base64(iv + ciphertext)
  static String encryptString(String plaintext, Uint8List key) {
    final encKey = enc.Key(key);
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(encKey, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);
    final combined = Uint8List(16 + encrypted.bytes.length);
    combined.setAll(0, iv.bytes);
    combined.setAll(16, encrypted.bytes);
    return base64.encode(combined);
  }

  /// Decrypt a string from base64(iv + ciphertext)
  static String? decryptString(String encryptedData, Uint8List key) {
    try {
      final combined = base64.decode(encryptedData);
      if (combined.length < 16) return null;
      final iv = enc.IV(Uint8List.fromList(combined.sublist(0, 16)));
      final cipherBytes = enc.Encrypted(Uint8List.fromList(combined.sublist(16)));
      final encKey = enc.Key(key);
      final encrypter = enc.Encrypter(enc.AES(encKey, mode: enc.AESMode.cbc));
      return encrypter.decrypt(cipherBytes, iv: iv);
    } catch (_) {
      return null;
    }
  }

  /// Encrypt binary data, returns Uint8List(iv + ciphertext)
  static Uint8List encryptBinary(Uint8List data, Uint8List key) {
    final encKey = enc.Key(key);
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(encKey, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encryptBytes(data, iv: iv);
    final combined = Uint8List(16 + encrypted.bytes.length);
    combined.setAll(0, iv.bytes);
    combined.setAll(16, encrypted.bytes);
    return combined;
  }

  /// Decrypt binary data from Uint8List(iv + ciphertext)
  static Uint8List? decryptBinary(Uint8List encryptedData, Uint8List key) {
    try {
      if (encryptedData.length < 16) return null;
      final iv = enc.IV(Uint8List.fromList(encryptedData.sublist(0, 16)));
      final cipherBytes = enc.Encrypted(Uint8List.fromList(encryptedData.sublist(16)));
      final encKey = enc.Key(key);
      final encrypter = enc.Encrypter(enc.AES(encKey, mode: enc.AESMode.cbc));
      final decrypted = encrypter.decryptBytes(cipherBytes, iv: iv);
      return Uint8List.fromList(decrypted);
    } catch (_) {
      return null;
    }
  }

  /// Verify password: derive key from password+salt, try to decrypt the stored encrypted key
  static Map<String, dynamic> verifyPassword(
      String password, Uint8List salt, String encryptedKey) {
    try {
      final derivedKey = deriveKey(password, salt);
      final decrypted = decryptString(encryptedKey, derivedKey);
      if (decrypted == null) return {'valid': false, 'key': null};
      final keyBytes = base64.decode(decrypted);
      if (keyBytes.length != _keyLength) return {'valid': false, 'key': null};
      return {'valid': true, 'key': Uint8List.fromList(keyBytes)};
    } catch (_) {
      return {'valid': false, 'key': null};
    }
  }

  /// Convert key to base64 for storage
  static String keyToBase64(Uint8List key) => base64.encode(key);

  /// Check password strength
  static Map<String, dynamic> checkPasswordStrength(String password) {
    final feedback = <String>[];
    var score = 0;

    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.length >= 16) score++;
    if (RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    } else {
      feedback.add('Add lowercase letters');
    }
    if (RegExp(r'[A-Z]').hasMatch(password)) {
      score++;
    } else {
      feedback.add('Add uppercase letters');
    }
    if (RegExp(r'[0-9]').hasMatch(password)) {
      score++;
    } else {
      feedback.add('Add numbers');
    }
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) {
      score++;
    } else {
      feedback.add('Add special characters');
    }
    if (RegExp(r'(.)\1{2,}').hasMatch(password)) {
      score--;
      feedback.add('Avoid repeated characters');
    }
    for (final p in ['password', '123456', 'qwerty', 'admin']) {
      if (password.toLowerCase().contains(p)) {
        score -= 2;
        feedback.add('Avoid common words');
        break;
      }
    }
    score = score.clamp(0, 10);
    String label;
    if (score < 4) {
      label = 'weak';
    } else if (score < 7) {
      label = 'medium';
    } else {
      label = 'strong';
    }
    return {'score': score, 'label': label, 'feedback': feedback};
  }
}
