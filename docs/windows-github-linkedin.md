# Windows demo, GitHub, and LinkedIn plan

This is the plan for finishing the Windows Flutter demo on a Windows laptop, then publishing ZelqoPay as one GitHub monorepo and one LinkedIn project.

Do not commit secrets, OTP codes, database URLs, API keys, or personal inbox addresses.

## Recommendation

**Use one monorepo and one LinkedIn project.**

ZelqoPay is one product: Laravel Go API, Nuxt wallet and admin, Flutter clients, shared docs, and one live deploy. A recruiter should open one README, one live URL, and one demo reel.

| Approach | Why it is weaker here |
| --- | --- |
| Three GitHub repos (`backend`, `web`, `app`) | Splits the story. CORS, UUID v7, kobo ledger, and the live URLs only make sense together. |
| Three LinkedIn projects | Looks like three unfinished apps. LinkedIn Projects is a short text block; three entries bury the live wallet. |
| One monorepo, one LinkedIn project | Matches how the system actually runs. Screenshots and the combined video sit in one place. |

Keep the folders `backend/`, `web/`, and `app/` inside the monorepo. That is enough structure. Do not split remotes unless a later employer requires separate ownership.

LinkedIn order that works in 2026:

1. **Projects** entry named ZelqoPay, with screenshots and links added through **Add media**.
2. **Featured** cards for the live site, the GitHub repo, and the demo video.
3. One short post that points at the live wallet.

The old Project URL field is gone for new projects. Add GitHub and the live site with **Add media → Add a link**.

## Current state

Already done on the MacBook:

- Live web: https://zelqopay-web.zelqopay.workers.dev
- Live API: https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud
- Demo shots and videos for web, Android, iOS, and macOS under `docs/demo/`
- Combined highlight: `docs/demo/videos/zelqopay-demo.mp4`

Still missing:

- Windows screenshots and video
- Console screenshots from Laravel Cloud, Cloudflare, and mail
- LinkedIn project, Featured items, and post

The MacBook publish prep added a root `.gitignore`, `web/.env.example`, live README links, recaptured admin user screenshots, and `load/LIVE-REPORT.md`.

The Windows runner exists at `app/windows/`. The window title and product name are now `ZelqoPay`. The `.exe` file name stays `zelqopay.exe`. Flutter app icons use the ZelqoPay Z mark. See the icon audit below.

`web/.env` only contains public API URLs. Still keep real `.env` files out of git. Add `web/.env.example` before publishing.

## Windows title

Flutter generated the Windows runner from the Dart package name `zelqopay`. The visible title is now `ZelqoPay`:

- `app/windows/runner/main.cpp` creates the window with `L"ZelqoPay"`
- `app/windows/runner/Runner.rc` sets `FileDescription` and `ProductName` to `ZelqoPay`
- `app/windows/CMakeLists.txt` still sets `BINARY_NAME` to `zelqopay`, so the executable stays `zelqopay.exe`

Copy or pull this repo onto Windows before capturing, so the title bar shows `ZelqoPay`.

## Flutter icon audit

The brand file is `logo/zelqopay-logo.png`: Z mark plus ZelqoPay wordmark on black. App icons should use the **Z mark only**. The wordmark is unreadable at 16–48 px. That was the earlier Flutter icon decision.

| Surface | File | Result |
| --- | --- | --- |
| In-app Flutter logo | `app/assets/logo.png` | Full logo with wordmark. Correct for login and home. |
| Android launcher | `app/android/app/src/main/res/mipmap-*/ic_launcher.png` | Z mark on the dark canvas. Correct. |
| Android adaptive icon | `mipmap-anydpi-v26/ic_launcher.xml` | Same Z mark, canvas `#05070A`. Correct. |
| iOS App Icon | `app/ios/Runner/Assets.xcassets/AppIcon.appiconset/` | Z mark on black. Correct. |
| macOS App Icon | `app/macos/Runner/Assets.xcassets/AppIcon.appiconset/` | Z mark on black. Correct. |
| Windows icon | `app/windows/runner/resources/app_icon.ico` | Z mark on black. Correct. The `.ico` now includes 16, 32, 48, and 256 px frames. |
| Web favicon | `web/public/favicon.ico` | Z mark. Correct. |
| Web logo | `web/public/logo.png` | Full logo with wordmark. Correct. |

None of the Flutter launcher icons are the default Flutter logo.

Optional polish, not a blocker for the Windows demo:

- iOS `LaunchImage.png` is still the empty Flutter placeholder. The home screen icon is already the Z mark.
- Android launch background is a solid canvas colour with no logo.

## Part 1 — Windows laptop, run in Cursor

Windows cannot be built on this MacBook. Do this on the Windows laptop that already has Flutter. Open the ZelqoPay folder in Cursor, then paste the prompts below into Cursor Agent, in order.

Native Flutter talks to Laravel Cloud directly. CORS does not apply.

### Prompt 0 — get the code onto Windows

If GitHub already exists:

```text
Clone or pull the ZelqoPay monorepo into this folder. Do not copy backend/.env or any secrets. Then list the top-level folders and confirm app/, backend/, web/, and docs/ are present.
```

If GitHub does not exist yet, copy the project from the MacBook with USB or a zip. Leave out `backend/.env`, `web/.env`, `app/build/`, `web/node_modules/`, and `web/.output/`. Then open that folder in Cursor.

### Prompt 1 — check the Windows Flutter toolchain

```text
This is the ZelqoPay Flutter wallet. I am on Windows. Run flutter doctor, flutter config --enable-windows-desktop, and flutter devices. Confirm Visual Studio Desktop development with C++ is installed. If anything required for a Windows desktop build is missing, tell me exactly what to install. Do not change app code yet.
```

`flutter doctor` must show Flutter, Windows Version, and Visual Studio with **Desktop development with C++**. If Visual Studio is missing, install Visual Studio 2022 Community with that workload and the Windows 10 or 11 SDK, then run Prompt 1 again.

### Prompt 2 — confirm the Windows title and icon before capture

```text
Check the Windows runner before I record a demo. Confirm app/windows/runner/main.cpp creates the window titled ZelqoPay, Runner.rc ProductName is ZelqoPay, and app/windows/runner/resources/app_icon.ico is the ZelqoPay Z mark. If the title is still zelqopay, fix those display strings. Do not rename the Dart package. Then show me the files you changed.
```

The MacBook already set the title and product name to `ZelqoPay`. Prompt 2 should only verify.

### Prompt 3 — run the Windows app against the live API

```text
From the app folder, run flutter pub get, then flutter run -d windows --dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api. Wait until the ZelqoPay window opens. Tell me if login is visible. Do not print OTP codes or tokens.
```

When the window opens, sign in as `ada@zelqopay.test` with password `password`. Confirm Ada’s live naira balance loads. Then stop the run with `q` in the Flutter terminal, or ask Cursor to stop it.

If login fails, ask Cursor to show the error card text. Do not paste tokens.

### Prompt 4 — capture Windows screenshots and video

Create the output folder first, then start recording, then drive the app.

```text
Create docs/demo/screenshots/windows if it does not exist. I will start a Windows screen recording of the ZelqoPay window. Then, from the app folder, run:

$env:DEMO_SCREENSHOT_DIR = "..\docs\demo\screenshots\windows"
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/demo_capture_test.dart -d windows --dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api

The drive must sign in as Ada, walk login, register, home, activity, pay, and profile, and switch dark and light. Save the 15 screenshots with the same names used in docs/demo/screenshots/macos. Do not print OTP codes or tokens.
```

Recording, while that drive runs:

1. Open the ZelqoPay window and leave it unobstructed.
2. Start Xbox Game Bar with `Win+G`, or OBS.
3. Record only after the window title says `ZelqoPay`.
4. Stop recording after the signed-out light login appears.
5. Save the raw file as `docs/demo/raw/windows-full.mp4`.

If `flutter drive` screenshots fail on Windows, use this fallback prompt:

```text
flutter drive did not write Windows screenshots. Watch the drive output for ZELQO_CAPTURE: lines. After each marker, take a screenshot of the ZelqoPay window only with Win+Shift+S and save it as docs/demo/screenshots/windows/<marker-name>.png. Capture all 15 shots in dark and light. Reject any shot that still says Loading or shows a blank balance.
```

Required Windows shots:

| File | What it must show |
| --- | --- |
| `login-dark.png` / `login-light.png` | Login form, title bar ZelqoPay |
| `register-dark.png` / `register-light.png` | Create wallet |
| `home-dark.png` / `home-light.png` | Ada, live naira balance, recent activity |
| `activity-dark.png` / `activity-light.png` | Filters and rows, after loading finishes |
| `pay-fund-dark.png` / `pay-fund-light.png` | Fund tab |
| `pay-send-dark.png` / `pay-send-light.png` | Send tab |
| `profile-dark.png` / `profile-light.png` | Appearance switch |
| `login-light-signed-out.png` | Signed out in light theme |

Reject any shot that still says Loading, shows a blank balance, captures the desktop behind the window, or shows the title `zelqopay`.

### Prompt 5 — trim the Windows video

```text
Trim docs/demo/raw/windows-full.mp4 to the ZelqoPay window walkthrough. Start on dark login and end on light signed-out login. Crop out the desktop, taskbar, and Game Bar overlay if they are in frame. Write docs/demo/videos/windows.mp4. Keep both dark and light on camera. Report the duration.
```

If ffmpeg is missing on Windows:

```text
Install ffmpeg if needed, then trim and crop the Windows demo recording as specified.
```

### Prompt 6 — copy the Windows media back to the MacBook

```text
List docs/demo/screenshots/windows and docs/demo/videos/windows.mp4. Confirm there are 15 PNGs and one MP4. I will copy those files back to the MacBook repo.
```

Copy these back:

- `docs/demo/screenshots/windows/*.png`
- `docs/demo/videos/windows.mp4`

### Prompt 7 — rebuild the combined reel on the MacBook

After the Windows files are back on the MacBook:

```text
Windows demo media is now in docs/demo. Rebuild docs/demo/videos/zelqopay-demo.mp4 as a 1920x1080 concat in this order: web, android, ios, macos, windows. Update docs/demo/README.md to include Windows. Do not commit unless I ask.
```

Use a wide Windows window so the navigation rail is visible, matching macOS.
## Part 2 — GitHub monorepo

The folder is not a git repository yet.

### 1. Make the repo safe to publish

Add a root `.gitignore` that covers:

- `.DS_Store`
- `backend/.env`
- `web/.env`
- `web/.env.*`
- `app/build/`
- `web/node_modules/`
- `web/.output/`
- `docs/demo/raw/`

Keep `backend/.env.example`. Add `web/.env.example` with the public API URL placeholders.

Before the first commit, scan for secrets:

- `backend/.env`
- `RESEND_API_KEY`
- `PAYSTACK_SECRET_KEY`
- `DATABASE_URL` with a real password
- Laravel Cloud or Cloudflare tokens
- OTP codes in screenshots or logs

Admin user-list screenshots currently include a personal Gmail address. Recapture `admin-users-*.png` after hiding or removing that row, or crop the list to seed accounts only.

Do not put production tokens in the README. Seed logins are fine if the README labels them as demo accounts.

### 2. README a visitor can use in 30 seconds

Update the root `README.md` so it no longer says live deploy is out of scope. Put this near the top:

- One sentence: NGN wallet with ledger, Nuxt admin, Flutter clients
- Live web URL
- Live API health URL: `https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/up`
- Stack: Laravel Go, Postgres, Redis, Nuxt 4, Flutter, Cloudflare Workers, Laravel Cloud
- Demo GIF or the combined video link
- Screenshot row: web home, Android home, iOS home, macOS home, Windows home
- Seed logins
- Architecture diagram from `docs/architecture.md`

GitHub READMEs cannot play `.mp4` inline reliably. Upload `docs/demo/videos/zelqopay-demo.mp4` to the GitHub repo, and also put a still from the web home screen at the top.

### 3. Create the GitHub repo

Suggested name: `zelqopay`

Suggested description: `NGN digital wallet with a double-entry ledger, Nuxt admin, and Flutter apps for Android, iOS, macOS, and Windows.`

Suggested topics: `laravel`, `go`, `nuxt`, `flutter`, `fintech`, `wallet`, `postgresql`, `cloudflare`

Visibility: **public**, unless you want the BRD private. If the BRD should stay private, leave `ZelqoPay BRD.md` out of the public repo.

Commands, after the ignore file and README are ready:

```bash
git init
git add .
git status
git commit -m "Publish ZelqoPay wallet monorepo with live demo media."
gh repo create zelqopay --public --source=. --remote=origin --push
```

Review `git status` before commit. Do not add `.env` files.

CI already exists at `.github/workflows/ci.yml` for backend tests, Nuxt build, and Flutter tests. After the first push, confirm the Actions tab is green.

### 4. What belongs in the public repo

Include:

- `backend/`, `web/`, `app/`, `docs/`, `load/`, `logo/`
- Demo screenshots and videos
- Deploy and architecture docs

Leave out:

- `.env` files
- `node_modules`, `.output`, Flutter `build/`
- Local database dumps
- Raw untrimmed recordings

Demo videos are small enough for normal git. Use Git LFS only if a later combined reel exceeds GitHub’s 100 MB file limit.

## Part 3 — Screenshots to take outside the apps

Take these on the MacBook. Crop browser chrome only when it helps. Blur secrets, account emails, tokens, and connection strings.

Store them in `docs/portfolio/` so LinkedIn and the README can reuse them.

### Laravel Cloud

1. Application overview with the production URL visible
2. Latest successful deploy
3. Processes: API, queue worker, scheduler
4. Environment variable **names** only, with values hidden
5. Attached Postgres, with host and password hidden
6. Attached Redis, with the URL hidden
7. Logs or metrics showing the API serving traffic
8. Browser shot of `https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/up`

### Cloudflare

1. Workers overview for `zelqopay-web`
2. Latest deployment and version
3. The live URL `https://zelqopay-web.zelqopay.workers.dev`
4. Build or deploy log that shows a successful Wrangler publish
5. Optional: custom domain page, if you add one later

### Database

If the live API uses Supabase:

1. Project overview
2. Table editor showing `users`, `wallets`, `ledger_entries`, or `transactions`
3. Hide connection strings and passwords

Do not screenshot the SQL editor with a full connection URI.

### Paystack

1. Test dashboard
2. Webhook URL pointing at the Laravel Cloud API
3. Hide secret keys

If live funding used mock checkout, say that in the caption.

### Email

Live inbox notifications were `Failed` during the Mac demo, and `MAIL_FROM_ADDRESS=onboarding@resend.dev` can only deliver to the Resend account email. Capture mail honestly:

1. Resend dashboard: API key hidden, sender status visible
2. One delivered message if you can send to the Resend account inbox: welcome, OTP, funding, or transfer
3. If live mail still fails, screenshot the branded HTML from local Mailpit or the log mailer, and caption it as local mail
4. Never screenshot an OTP code that still works, and never screenshot the Resend account email if you want that address private

### Product shots already captured

Reuse these from `docs/demo/screenshots/`:

- Web login, home, activity, send, KYC, admin, dark and light
- Android, iOS, and macOS home in dark and light
- After Part 1, Windows home in dark and light

LinkedIn does not need all 50 web shots. Pick 8 to 12 strong images.

### Load test

Optional extra: `load/REPORT.md` results. Caption it as a local k6 run, 100 virtual users, not a production capacity claim.

## Part 4 — LinkedIn

Create **one** project.

### Project fields

- **Name:** ZelqoPay — NGN digital wallet
- **Dates:** December 2026
- **Skills:** Go, Laravel, Nuxt.js, Flutter, PostgreSQL, Redis, Cloudflare
- **Description:** use the draft below

```text
ZelqoPay is an NGN wallet I built end to end: a Laravel Go API with a double-entry ledger, a Nuxt wallet and admin console, and Flutter apps for Android, iOS, macOS, and Windows.

Users can register, sign in with a password or email OTP, fund through Paystack sandbox or mock checkout, send money, and review activity. Admins can inspect users and transactions, review KYC, and reconcile.

The live web app is on Cloudflare Workers. The API runs on Laravel Cloud. Amounts are stored in kobo, and every primary key is a UUID v7.
```

### Media to attach

Add media in this order:

1. Link: live web app
2. Link: GitHub monorepo
3. Link: combined demo video, after it is on GitHub or YouTube
4. Image: web home, dark
5. Image: web home, light
6. Image: Android home
7. Image: iOS home
8. Image: macOS home
9. Image: Windows home
10. Image: Nuxt admin
11. Image: Laravel Cloud deploy
12. Image: Cloudflare Worker

LinkedIn image uploads accept PNG or JPEG, up to 100 MB. The demo videos are small enough if you upload a compressed MP4 through Featured or a post. If LinkedIn rejects the video file, host it on YouTube as unlisted and add that link.

### Featured section

Pin three cards:

1. Live wallet
2. GitHub repo
3. Demo video or architecture screenshot

Featured is more visible than Projects because each item gets an image.

### Post

One post is enough. Suggested copy:

```text
I built ZelqoPay, an NGN wallet with a Laravel Go ledger, a Nuxt admin console, and Flutter apps for Android, iOS, macOS, and Windows.

Live app: https://zelqopay-web.zelqopay.workers.dev
Code: [GitHub URL]
```

Attach the web home screenshot and, if possible, a short clip from `zelqopay-demo.mp4`.

Do not put seed passwords in the LinkedIn post. Keep them on the GitHub README.

## Suggested order of work

1. Windows title and multi-size Z-mark icon are done on the MacBook.
2. Add root `.gitignore`, `web/.env.example`, and README live-demo updates.
3. Recapture admin user screenshots without personal emails.
4. Create the public GitHub monorepo and confirm CI.
5. On the Windows laptop, open the repo in Cursor and run Prompts 0–6.
6. Copy Windows screenshots and video back to the MacBook, then run Prompt 7.
7. Take Laravel Cloud, Cloudflare, database, Paystack, and mail screenshots.
8. Add the LinkedIn project, Featured cards, and one post.

## What not to publish

- `.env` files, API keys, database passwords, Paystack secrets
- OTP codes
- Personal emails from the admin user list
- Laravel Cloud or Cloudflare tokens
- A claim that live email delivery is complete while inbox rows are still `Failed`
- Separate LinkedIn projects for backend, web, and Flutter
