# Flutter Security App — Screen Protection Setup

A Flutter app (read-only todo list from [JSONPlaceholder](https://jsonplaceholder.typicode.com/todos)) that demonstrates **blocking screenshots and screen recording on both Android and iOS** using the most popular cross-platform package [`screen_protector`](https://pub.dev/packages/screen_protector).

Protection is enabled automatically at startup, re-applied when the app resumes, and can be toggled from the shield button in the header (persisted across restarts).

---

## Platform support

| Platform | Package / mechanism | Screenshots | Screen recording |
|---|---|---|---|
| Android | `FLAG_SECURE` (native + `screen_protector` 1.5.3) | Blocked | Blocked (black frames) |
| iOS | Secure-layer technique (screen_protector → ScreenProtectorKit) | Blank capture | Blank capture |

Package used: **`screen_protector: ^1.5.3`** (326 likes, ~119k downloads/month, Android + iOS, SwiftPM-ready).

---

## Requirements

- Flutter `3.50.x` (this project was created with Flutter 3.50.2 / Dart 3.14.2)
- Android SDK with AGP 9.x (default for new Flutter projects)
- Xcode + Swift Package Manager (CocoaPods optional; a standard `ios/Podfile` is included)
- For iOS verification: a **physical iPhone** (the Simulator cannot enforce capture protection — see [Verification](#step-7--verify-on-real-devices))

---

## Step 1 — Add dependencies

`pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  screen_protector: ^1.5.3
  shared_preferences: ^2.5.6   # for the persisted protection toggle (optional)
```

Or run:

```bash
flutter pub add screen_protector shared_preferences
flutter pub get
```

---

## Step 2 — Create the Dart wrapper

Create `lib/core/security/screen_security.dart`:

```dart
import 'package:flutter/services.dart';
import 'package:screen_protector/screen_protector.dart';

/// Blocks screenshots and screen recording of app content on Android and iOS.
abstract final class ScreenSecurity {
  static const _channel = MethodChannel('screen_protector');

  /// Enables screenshot and screen-recording protection.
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

  /// `screen_protector` implements recording protection natively on iOS but
  /// does not expose it in its Dart API. On Android, FLAG_SECURE already
  /// covers screen recording and this call safely returns false.
  static Future<void> _setRecordingProtection(String method) async {
    try {
      await _channel.invokeMethod<dynamic>(method);
    } catch (_) {
      // Best-effort extra layer; screenshot prevention still applies.
    }
  }
}
```

Why the extra `MethodChannel` calls? The package's Dart API only exposes
`preventScreenshotOn()` / `preventScreenshotOff()`, while its iOS plugin also
handles `preventScreenRecordOn` / `preventScreenRecordOff` natively. Calling
them gives explicit recording protection on iOS.

---

## Step 3 — Enable at startup and re-apply after render/resume

### 3.1 Startup (`lib/main.dart`)

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final securityCubit = SecurityCubit(preferences: SecurityPreferences());
  await securityCubit.initialize(); // loads preference and applies protection

  // ... create repository ...

  runApp(TodoApp(todoRepository: todoRepository, securityCubit: securityCubit));
}
```

### 3.2 Re-apply after the first frame and on resume (`lib/app.dart`)

On iOS, plugin registration can happen **before the Flutter window/scene exists**,
so a call made only in `main()` may not attach the secure layer. Re-apply once
the first frame is rendered and whenever the app returns to the foreground:

```dart
class TodoApp extends StatefulWidget {
  // ...
}

class _TodoAppState extends State<TodoApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.securityCubit.reapply();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.securityCubit.reapply();
    }
  }

  // build() ...
}
```

### 3.3 `SecurityCubit` (`lib/core/security/security_cubit.dart`)

```dart
class SecurityState extends Equatable {
  const SecurityState({required this.isProtected});
  final bool isProtected;

  @override
  List<Object?> get props => [isProtected];
}

class SecurityCubit extends Cubit<SecurityState> {
  SecurityCubit({required this._preferences})
    : super(const SecurityState(isProtected: true));

  final SecurityPreferences _preferences;

  Future<void> initialize() async {
    await _apply(await _preferences.isProtectionEnabled());
  }

  Future<void> setProtectionEnabled(bool enabled) async {
    await _preferences.setProtectionEnabled(enabled);
    await _apply(enabled);
  }

  /// Re-applies protection after the window/scene becomes active.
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
```

> If you don't need a toggle, you can skip `SecurityCubit` and call
> `ScreenSecurity.enable()` in `main()` and again from a post-frame callback /
> `AppLifecycleState.resumed` observer.

---

## Step 4 — Android configuration

### 4.1 Native `FLAG_SECURE` from the first frame

`android/app/src/main/kotlin/com/example/flutter_security_app/MainActivity.kt`:

```kotlin
package com.example.flutter_security_app

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Block screenshots and screen recording from the very first frame,
        // before the Flutter engine and plugins are initialized.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
```

This closes the short gap before `ScreenSecurity.enable()` runs.

### 4.2 Built-in Kotlin for AGP 9

`android/gradle.properties`:

```properties
org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
android.useAndroidX=true
# This newDsl flag was added by the Flutter template
android.newDsl=false
# Required by screen_protector 1.5.3 on AGP 9
android.builtInKotlin=true
```

Why? `screen_protector` 1.5.3 only applies the Kotlin Gradle plugin when AGP < 9,
assuming AGP 9 uses built-in Kotlin. The Flutter 3.50 template sets
`android.builtInKotlin=false`, which leaves the plugin's Kotlin source uncompiled
(`cannot find symbol ScreenProtectorPlugin`). Setting it to `true` fixes the build.

> Flutter may still print a deprecation warning that `screen_protector` applies
> the Kotlin Gradle Plugin. The build succeeds; a future Flutter version may
> require an updated plugin.

Alternative workaround (from the plugin's issue tracker): add this to
`android/build.gradle.kts` instead of changing `builtInKotlin`:

```kotlin
subprojects {
    if (name == "screen_protector") {
        pluginManager.withPlugin("com.android.library") {
            apply(plugin = "kotlin-android")
        }
    }
}
```

---

## Step 5 — iOS configuration

### 5.1 Swift Package Manager (default)

`screen_protector` 1.5.3 is SwiftPM-ready and pulls
[`ScreenProtectorKit`](https://github.com/prongbang/ScreenProtectorKit) 1.5.1.
No manual Xcode changes are needed: Flutter generates the Swift package and
registers `ScreenProtectorPlugin` via `GeneratedPluginRegistrant` in
`AppDelegate.didInitializeImplicitFlutterEngine`.

Keep the existing `SceneDelegate` (`class SceneDelegate: FlutterSceneDelegate {}`)
as Flutter manages the scene lifecycle. `screen_protector` hooks into the
Flutter engine/application delegate; Dart lifecycle handling in Step 3.2
re-applies protection after the window exists and on resume.

### 5.2 Keep a `Podfile` so CocoaPods tooling works

Flutter 3.50 omits `ios/Podfile` by default, which can cause:

```text
[!] No `Podfile' found in the project directory.
```

This project includes `ios/Podfile` (`platform :ios, '15.0'`) and includes the
Pods xcconfigs in both Flutter xcconfig files:

`ios/Flutter/Debug.xcconfig`

```xcconfig
#include? "Pods/Target Support Files/Pods-Runner/Pods-Runner.debug.xcconfig"
#include "Generated.xcconfig"
```

`ios/Flutter/Release.xcconfig`

```xcconfig
#include? "Pods/Target Support Files/Pods-Runner/Pods-Runner.release.xcconfig"
#include "Generated.xcconfig"
```

Then run (or let `flutter run` / `flutter build ios` run it):

```bash
cd ios && pod install
```

If you later want a pure SwiftPM project, remove the Podfile/Pods integration
and the two `#include?` lines; Flutter will print a warning either way while all
plugins are SPM packages. Keep the Podfile if `pod install` is part of your workflow.

### 5.3 iOS behaviour and limitations

- iOS has **no public API** to hard-block screenshots. `screen_protector` uses
  the secure-layer technique (secure `UITextField` hosting the app content):
  captures made on a **physical device** show blank/black content, including
  screen recordings.
- **iOS Simulator cannot enforce this.** Simulator windows are regular macOS
  windows; macOS/Simulator screenshots capture their pixels directly. This is a
  platform limitation, not a misconfiguration.
- iOS screen recording protection requires the iOS-specific
  `preventScreenRecordOn` call shown in Step 2 (already included).

---

## Step 6 — Optional persisted toggle UI

The app includes a shield button in the header that opens a "Privacy & security"
bottom sheet with a **Screen protection** switch.

| File | Purpose |
|---|---|
| `lib/core/security/security_preferences.dart` | Saves the toggle using `SharedPreferencesAsync` (`screen_protection_enabled`, default `true`) |
| `lib/core/security/security_cubit.dart` | Applies/disables protection and exposes `SecurityState.isProtected` |
| `lib/features/security/presentation/widgets/security_sheet.dart` | Bottom sheet UI with the switch |
| `lib/features/todos/presentation/pages/todo_page.dart` | Header shield button (turns error-colored when protection is off) |

To force protection always on (no toggle), remove the sheet and call
`ScreenSecurity.enable()` at startup/reapply as described in Step 3.

---

## Step 7 — Verify on real devices

### Android (device or emulator)

```bash
flutter run -d <android-device-id>
```

- Press Power + Volume Down (or use the screenshot button): the system blocks
  the capture and the app content is not saved.
- Start screen recording: the captured frames show black/blank app content.
- Open the recent-apps switcher: the app preview should be blank.

### iOS (physical iPhone only)

```bash
flutter run --release -d <iphone-udid>
```

1. Wait until the todo UI has fully rendered (not the launch screen).
2. Take a screenshot (Power + Volume Up): the captured image should show the
   system status bar but **no app content** (blank/black area).
3. Open Control Center → Screen Recording and start recording: the recorded
   video should not contain the app content.
4. Return to the app from background: protection is re-applied automatically
   on resume.

Connect a device to list IDs with:

```bash
flutter devices
```

> Do not use the iOS Simulator or macOS screenshots of the Simulator window to
> verify protection — they bypass iOS capture protection by design.

---

## Project files

```text
lib/
├── main.dart                                      # App entry; initializes SecurityCubit
├── app.dart                                       # Re-applies protection after first frame/resume
├── core/security/
│   ├── screen_security.dart                       # screen_protector wrapper
│   ├── security_cubit.dart                        # Protection state + native sync
│   └── security_preferences.dart                  # Persisted toggle
└── features/security/presentation/widgets/
    └── security_sheet.dart                        # Privacy & security bottom sheet
android/app/src/main/kotlin/.../MainActivity.kt    # FLAG_SECURE from onCreate
android/gradle.properties                          # android.builtInKotlin=true
ios/Podfile                                        # Standard CocoaPods integration
ios/Flutter/{Debug,Release}.xcconfig               # Pods xcconfig includes
```

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| Android: `cannot find symbol ScreenProtectorPlugin` | Set `android.builtInKotlin=true` in `android/gradle.properties` (or apply the `kotlin-android` workaround from Step 4.2). |
| `[!] No Podfile found in the project directory` | Add `ios/Podfile` and the Pods `#include?` lines from Step 5.2, then run `cd ios && pod install`. |
| iOS: content still visible in screenshots | Verify on a **physical device** after the first frame renders. Ensure `SecurityCubit.reapply()` is called post-frame and on `AppLifecycleState.resumed`. Simulator cannot block captures. |
| iOS: recording still visible | Ensure `preventScreenRecordOn` is invoked (Step 2) and protection is enabled. Upgrade `screen_protector`/`ScreenProtectorKit` when a newer release is available. |
| Flutter prints KGP warning for `screen_protector` | Non-fatal. Keep `builtInKotlin=true`; upgrade the plugin when it migrates to built-in Kotlin. |
| Protection works but VoiceOver/accessibility behaves oddly on iOS | Known upstream limitation of the secure-layer technique in `screen_protector` 1.5.3 / ScreenProtectorKit 1.5.1 (accessibility tree can be collapsed to the secure text field). Track the plugin's GitHub issues. |

---

## References

- [`screen_protector` on pub.dev](https://pub.dev/packages/screen_protector)
- [`screen_protector` GitHub](https://github.com/prongbang/screen_protector)
- [`ScreenProtectorKit`](https://github.com/prongbang/ScreenProtectorKit)
- [`shared_preferences`](https://pub.dev/packages/shared_preferences)
- API used: `https://jsonplaceholder.typicode.com/todos`
