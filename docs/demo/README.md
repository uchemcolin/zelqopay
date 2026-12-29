# ZelqoPay live demo

Captured against the live deploy after `npx wrangler deploy`.

- Web: https://zelqopay-web.zelqopay.workers.dev
- API: https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud

Seed logins use password `password`: `ada@zelqopay.test`, `chidi@zelqopay.test`, `bisi@zelqopay.test`, `admin@zelqopay.test`.

Windows capture was recorded on a Windows laptop. Flutter web and Linux were out of scope.

## Videos

- `videos/web.mp4` — live Nuxt wallet and admin, with dark and light theme switches (about 48s)
- `videos/android.mp4` — Android emulator (about 82s)
- `videos/ios.mp4` — iPhone 17 Pro Simulator (about 23s)
- `videos/macos.mp4` — cropped macOS ZelqoPay window (about 72s)
- `videos/windows.mp4` — Windows ZelqoPay window (about 84s)
- `videos/zelqopay-demo.mp4` — combined 1920×1080 highlight, web then Android then iOS then macOS then Windows

Videos are silent screen recordings. Each Flutter clip signs in as Ada, walks Home, Activity, Pay, and Profile, and switches dark and light.

## Screenshots

Dark and light shots are stored under:

- `screenshots/web/` — desktop and phone width for login, register, wallet, fund, send, withdraw, activity, KYC, inbox, and admin
- `screenshots/android/`
- `screenshots/ios/`
- `screenshots/macos/`
- `screenshots/windows/`

## Notes from the live capture

- Ada’s live balance during capture was ₦234,900.00 after the earlier ₦100 demo transfer.
- Inbox notifications on Laravel Cloud were still `Failed`, so mail delivery is not complete on the live worker.
- Admin KYC queue and reconciliation were empty.
- Admin user screenshots and the web demo video were cleaned before publish so the public media shows seed accounts only.
- Flutter demo builds used `--dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api`. Later app builds should use `/api/v1`.
