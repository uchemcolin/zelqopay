# Flutter setup

ZelqoPay's Flutter wallet targets Android, iOS, macOS, and Windows.

## This Mac

Installed for this build:

- Flutter 3.50.4 at `~/develop/flutter`
- Android Studio, Android SDK 36.1, AVD `Medium_Phone_API_36.1`
- Android SDK Command-line Tools, with licenses accepted

Add Flutter and the Android SDK to your shell:

```bash
export PATH="$HOME/develop/flutter/bin:$PATH"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
```

`flutter doctor` reports the Android, Xcode, and CocoaPods toolchains as ready.

Display names are `ZelqoPay` on Android, iOS, macOS, and Windows.

Installed for Apple builds:

- Xcode 26.0.1 at `/Applications/Xcode.app`
- CocoaPods 1.17.0
- macOS desktop enabled
- iOS simulators, including iPhone 17

The same Dart UI runs on Android, iOS, macOS, and Windows. Page loads show a spinner, clicked actions disable the button and show progress, and API failures show a readable error card with retry.

Local Apple project settings:

- iOS `Info.plist` allows local HTTP with `NSAllowsLocalNetworking`, so the simulator can call `http://127.0.0.1:8080/api`
- macOS Debug, Profile, and Release entitlements include `com.apple.security.network.client`
- Display names are `ZelqoPay`

This pass builds a local iOS Simulator app and a local macOS app. Signed device builds, TestFlight, and Mac App Store archives need an Apple Developer team and stay out of scope.

## Run

```bash
export PATH="$HOME/develop/flutter/bin:$PATH"
cd app
flutter run -d android
open -a Simulator
flutter run -d macos
flutter run -d ios
```

Local simulator and desktop builds:

```bash
flutter build ios --simulator
flutter build macos
```

Windows binaries need a Windows machine with Visual Studio Desktop development with C++. The `windows/` runner is generated here; `flutter build windows` is documented for that host. The Windows window title and product name are `ZelqoPay`.

## API URL

- Android emulator: `http://10.0.2.2:8080/api`
- iOS simulator, macOS, Windows: `http://127.0.0.1:8080/api`
- Live Laravel Cloud: `--dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api`
