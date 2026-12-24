import 'package:flutter/services.dart';
import 'package:screen_protector/screen_protector.dart';

/// Blocks screenshots and screen recording of app content on Android and iOS.
///
/// Uses [ScreenProtector] (Android `FLAG_SECURE`, iOS secure-layer protection)
/// and also enables the plugin's iOS screen-recording guard directly.
abstract final class ScreenSecurity {
  static const _channel = MethodChannel('screen_protector');

  /// Enables screenshot and screen-recording protection.
  ///
  /// Returns `true` when protection is active. Failures are swallowed so a
  /// platform hiccup can never prevent the app from starting.
  static Future<bool> enable() async {
    try {
      await ScreenProtector.preventScreenshotOn();
      await _setRecordingProtection('preventScreenRecordOn');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Disables screenshot and screen-recording protection.
  static Future<bool> disable() async {
    try {
      await _setRecordingProtection('preventScreenRecordOff');
      await ScreenProtector.preventScreenshotOff();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// `screen_protector` implements these methods natively (iOS) without
  /// exposing them on its Dart API. On Android `FLAG_SECURE` already covers
  /// recording, and the call safely reports `false`.
  static Future<void> _setRecordingProtection(String method) async {
    try {
      await _channel.invokeMethod<dynamic>(method);
    } catch (_) {
      // Best-effort extra layer; screenshot prevention still applies.
    }
  }
}
