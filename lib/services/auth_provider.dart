import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../services/encryption_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { loading, uninitialized, locked, unlocked }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.loading;
  Uint8List? _encryptionKey;
  Timer? _autoLockTimer;
  int _autoLockMinutes = 5;
  DateTime _lastActivity = DateTime.now();

  AuthStatus get status => _status;
  Uint8List? get encryptionKey => _encryptionKey;
  bool get isAuthenticated => _status == AuthStatus.unlocked;
  bool get isInitialized =>
      _status != AuthStatus.uninitialized && _status != AuthStatus.loading;

  Future<void> init() async {
    await StorageService.init();
    final initialized = await StorageService.isInitialized();
    _status =
        initialized ? AuthStatus.locked : AuthStatus.uninitialized;
    notifyListeners();
  }

  /// Set up master password for the first time
  Future<bool> setupPassword(String password) async {
    try {
      final salt = EncryptionService.generateSalt();
      final rawKey = EncryptionService.generateKey();
      final derivedKey = EncryptionService.deriveKey(password, salt);
      // Encrypt the raw key with derived key so we can verify password later
      final encryptedKey = EncryptionService.encryptString(
          base64.encode(rawKey), derivedKey);
      await StorageService.saveAppState(
        salt: salt,
        encryptedKey: encryptedKey,
        autoLockMinutes: _autoLockMinutes,
      );
      _encryptionKey = rawKey;
      _status = AuthStatus.unlocked;
      _startAutoLockTimer();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Login with password
  Future<bool> login(String password) async {
    try {
      final appState = await StorageService.getAppState();
      if (appState == null) return false;

      final result = EncryptionService.verifyPassword(
          password, appState.salt, appState.encryptedKey);

      if (result['valid'] == true) {
        _encryptionKey = result['key'] as Uint8List;
        _autoLockMinutes = appState.autoLockMinutes;
        _status = AuthStatus.unlocked;
        _startAutoLockTimer();
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Change master password
  Future<bool> changePassword(
      String currentPassword, String newPassword) async {
    try {
      final appState = await StorageService.getAppState();
      if (appState == null) return false;

      final result = EncryptionService.verifyPassword(
          currentPassword, appState.salt, appState.encryptedKey);
      if (result['valid'] != true) return false;

      // CRITICAL: keep the same raw vault key — every note and attachment is
      // encrypted with it. We only re-wrap that key using a key derived from
      // the new password. Generating a new raw key here would make all
      // previously stored data permanently undecryptable.
      final rawKey = result['key'] as Uint8List;
      final newSalt = EncryptionService.generateSalt();
      final newDerivedKey = EncryptionService.deriveKey(newPassword, newSalt);
      final newEncryptedKey = EncryptionService.encryptString(
          base64.encode(rawKey), newDerivedKey);

      await StorageService.saveAppState(
        salt: newSalt,
        encryptedKey: newEncryptedKey,
        autoLockMinutes: _autoLockMinutes,
      );
      _encryptionKey = rawKey;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Lock the app
  void lock() {
    _encryptionKey = null;
    _status = AuthStatus.locked;
    _autoLockTimer?.cancel();
    notifyListeners();
  }

  /// Clear all data and reset
  Future<void> clearAllData() async {
    await StorageService.clearAllData();
    _encryptionKey = null;
    _status = AuthStatus.uninitialized;
    _autoLockTimer?.cancel();
    notifyListeners();
  }

  void updateActivity() {
    _lastActivity = DateTime.now();
    _startAutoLockTimer();
  }

  void _startAutoLockTimer() {
    _autoLockTimer?.cancel();
    _autoLockTimer = Timer(Duration(minutes: _autoLockMinutes), () {
      if (_status == AuthStatus.unlocked) {
        lock();
      }
    });
  }

  @override
  void dispose() {
    _autoLockTimer?.cancel();
    super.dispose();
  }
}
