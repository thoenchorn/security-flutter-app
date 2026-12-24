import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_security_app/core/security/screen_security.dart';
import 'package:flutter_security_app/core/security/security_preferences.dart';

class SecurityState extends Equatable {
  const SecurityState({required this.isProtected});

  final bool isProtected;

  @override
  List<Object?> get props => [isProtected];
}

/// Owns the screen-protection setting and keeps the native protection in sync.
class SecurityCubit extends Cubit<SecurityState> {
  SecurityCubit({required this._preferences})
    : super(const SecurityState(isProtected: true));

  final SecurityPreferences _preferences;

  /// Applies the persisted protection setting. Call once at startup.
  Future<void> initialize() async {
    await _apply(await _preferences.isProtectionEnabled());
  }

  Future<void> setProtectionEnabled(bool enabled) async {
    await _preferences.setProtectionEnabled(enabled);
    await _apply(enabled);
  }

  /// Re-applies protection after the window/scene becomes active.
  ///
  /// The first call in [initialize] can happen before iOS has created its
  /// window, so protection is re-applied once the app has rendered and on
  /// every resume.
  Future<void> reapply() async {
    if (state.isProtected) {
      await ScreenSecurity.enable();
    }
  }

  Future<void> _apply(bool enabled) async {
    if (enabled) {
      await ScreenSecurity.enable();
    } else {
      await ScreenSecurity.disable();
    }
    emit(SecurityState(isProtected: enabled));
  }
}
