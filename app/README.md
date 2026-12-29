# ZelqoPay Flutter wallet

Native wallet for Android, iOS, macOS, and Windows. It talks to the same Laravel Go API as the Nuxt app.

## Features

- Password login and email OTP login
- Registration with first name, optional middle name, and last name
- Phone numbers: international with `+`, or Nigerian without `+`
- Balance card, hide/show, recent activity
- Activity filters and pagination
- Fund through the hosted checkout URL, send money
- Profile with name, email, phone, theme switch, and sign out
- Dark and light themes using the logo colours, including on login, register, home, activity, pay, and profile
- Register has a back button and a log-in link
- Fund, send, and withdraw from Home open the matching Pay tab
- Adaptive layout: bottom navigation on phones, rail on wide windows
- Shared loading spinners on page loads and button clicks
- Readable API errors with retry, including timeouts, connection failures, and session expiry

Admin operations stay on the Nuxt `/admin` console.

## Requirements

- Flutter 3.50.4
- Android SDK for Android builds
- Full Xcode and CocoaPods for iOS and macOS. This Mac has Xcode 26.0.1 and CocoaPods 1.17.0
- Visual Studio with Desktop development with C++ for Windows builds

Windows builds need Visual Studio with Desktop development with C++. Point a live build at Laravel Cloud with `--dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api/v1`.

## Run

Start the API on port 8080, with Supabase or MacBook Postgres in `backend/.env`, then:

```bash
flutter pub get
flutter run
flutter run -d macos
flutter run -d ios
flutter build ios --simulator
flutter build macos
```

iOS Simulator and macOS talk to `http://127.0.0.1:8080/api/v1`. The iOS runner allows that local HTTP, and the macOS sandbox allows outgoing network calls.

API bases:

- Android emulator: `http://10.0.2.2:8080/api/v1`
- iOS simulator, macOS, Windows: `http://127.0.0.1:8080/api/v1`
- Live Laravel Cloud: pass `--dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api/v1`

## Demo login

`ada@zelqopay.test` / `password`

## Tests

```bash
flutter test
```

Widget tests pump the login screen on phone and desktop widths.

## Project layout

```
lib/main.dart          app shell, theme, and routing
lib/screens/           login, register, home, activity, pay, profile
lib/widgets/           shared cards, loaders, error cards, theme toggle
lib/api/client.dart    Dio client, typed API errors, token storage, idempotency keys
lib/theme/zelqo_theme.dart
assets/logo.png
```

Platform runners live in `android/`, `ios/`, `macos/`, and `windows/`. Flutter web and Linux are out of scope.
