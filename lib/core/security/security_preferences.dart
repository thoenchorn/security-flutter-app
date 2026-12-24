import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's screen-protection preference.
class SecurityPreferences {
  SecurityPreferences([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _protectionKey = 'screen_protection_enabled';

  final SharedPreferencesAsync _preferences;

  Future<bool> isProtectionEnabled() async {
    return await _preferences.getBool(_protectionKey) ?? true;
  }

  Future<void> setProtectionEnabled(bool enabled) {
    return _preferences.setBool(_protectionKey, enabled);
  }
}
