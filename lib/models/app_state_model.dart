import 'dart:typed_data';

class AppStateModel {
  final Uint8List salt;
  final String encryptedKey;
  final int autoLockMinutes;
  final int lastActivity;

  AppStateModel({
    required this.salt,
    required this.encryptedKey,
    required this.autoLockMinutes,
    required this.lastActivity,
  });
}
