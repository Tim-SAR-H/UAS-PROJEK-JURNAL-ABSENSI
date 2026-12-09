import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Jembatan Dart ke kode native Android lewat MethodChannel (Materi P10).
///
/// Nama channel harus sama persis dengan `channelName` di MainActivity.kt.
/// Di platform selain Android (web, Windows) fitur ini dilewati dan
/// method mengembalikan false / null, sehingga layar bisa memakai cadangan SnackBar.
class NativeService {
  NativeService({
    this._channel = const MethodChannel(channelName),
    bool? isAndroid,
  }) : _isAndroid = isAndroid ??
            (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  static const String channelName = 'com.teamsarh.jurnalabsensi/native';

  final MethodChannel _channel;
  final bool _isAndroid;

  bool get isSupported => _isAndroid;

  /// Menampilkan Toast native Android. Mengembalikan true jika Toast tampil.
  Future<bool> showToast(String message, {bool isLong = false}) async {
    if (!_isAndroid || message.trim().isEmpty) return false;
    try {
      final shown = await _channel.invokeMethod<bool>('showToast', {
        'message': message,
        'isLong': isLong,
      });
      return shown ?? false;
    } on PlatformException catch (e) {
      debugPrint('Toast native gagal: ${e.code} ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Getar singkat sebagai umpan balik. Mengembalikan false jika perangkat tidak punya vibrator.
  Future<bool> vibrate({int durationMs = 80}) async {
    if (!_isAndroid) return false;
    try {
      final done = await _channel.invokeMethod<bool>('vibrate', {
        'durationMs': durationMs,
      });
      return done ?? false;
    } on PlatformException catch (e) {
      debugPrint('Getar native gagal: ${e.code} ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Level baterai perangkat (0-100), atau null jika tidak tersedia.
  Future<int?> getBatteryLevel() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<int>('getBatteryLevel');
    } on PlatformException catch (e) {
      debugPrint('Baterai tidak terbaca: ${e.code} ${e.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
