# ZelqoPay

NGN digital wallet with a double-entry ledger, a Nuxt wallet and admin console, and Flutter apps for Android, iOS, macOS, and Windows.

Every application primary key and foreign key is a UUID v7. Amounts are stored in kobo. Names are stored as `firstname`, `middlename` (optional), and `lastname`. Phone numbers are accepted as an international number with `+` or a Nigerian number without `+`.

## Live demo

- Web: https://zelqopay-web.zelqopay.workers.dev
- API health: https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/up
- Combined walkthrough: [docs/demo/videos/zelqopay-demo.mp4](docs/demo/videos/zelqopay-demo.mp4)
- Capture notes: [docs/demo/README.md](docs/demo/README.md)

![Ada wallet home on the live web app](docs/demo/screenshots/web/home-dark-desktop.png)

| Web | Android | iOS | macOS |
| --- | --- | --- | --- |
| ![Web home](docs/demo/screenshots/web/home-dark-desktop.png) | ![Android home](docs/demo/screenshots/android/home-dark.png) | ![iOS home](docs/demo/screenshots/ios/home-dark.png) | ![macOS home](docs/demo/screenshots/macos/home-dark.png) |

Windows capture is documented in [docs/windows-github-linkedin.md](docs/windows-github-linkedin.md). Flutter web and Linux are out of scope.

The live stack is Laravel Cloud for the API, worker, and scheduler, Cloudflare Workers for Nuxt, Postgres, and Redis.

## Demo logins

These are seed accounts on the live demo. Password for every seed account: `password`

| Role | Login | Name |
| --- | --- | --- |
| Admin | `admin@zelqopay.test` | Zelqo Admin |
| Verified user | `ada@zelqopay.test` | Ada Chioma Okafor |
| Verified user | `chidi@zelqopay.test` | Chidi Nwosu |
| Unverified user | `bisi@zelqopay.test` | Bisi Ade |

Login accepts password or email OTP. Live inbox rows can still show `Failed` while mail uses the Resend onboarding sender.

## Repository layout

| Path | What it is |
| --- | --- |
| `backend/` | Laravel Go API, queue worker, scheduler, mail, and Docker Compose |
| `web/` | Nuxt 4 wallet and `/admin` console |
| `app/` | Flutter wallet |
| `docs/` | Schema, architecture, deploy plans, locking, Flutter setup, and demo media |
| `load/` | k6 scripts and reports |
| `logo/` | Brand mark used by the apps and emails |

## Run with Docker

PostgreSQL stays outside Compose. Use Supabase for now, or switch `backend/.env` back to the MacBook Postgres. Compose lives with the backend and does not start Postgres, MinIO, or S3.

For MacBook Postgres, create the database once:

```sql
CREATE DATABASE zelqopay;
```

Set `DATABASE_URL` and `DOCKER_DATABASE_URL` in `backend/.env`. Docker uses `DOCKER_DATABASE_URL`. Supabase needs `sslmode=require`. MacBook containers use `host.docker.internal`. Copy `web/.env.example` to `web/.env` when the Nuxt app should call a non-default API.

```bash
cd backend
docker compose up --build
```

| Service | URL |
| --- | --- |
| API | http://localhost:8080 |
| Nuxt wallet and admin | http://localhost:3100 |
| Mailpit (optional local inbox) | http://localhost:8025 |
| Database | Supabase, or MacBook Postgres on localhost:5432 |
| Redis | localhost:6379 |

Host ports `8080` and `3100` are used because `8000` and `3000` are often already taken. If Nuxt starts on `3001`, that origin is already allowed by `CORS_ALLOWED_ORIGINS`. Native Flutter apps are unaffected by CORS.

KYC files are stored on Laravel's local disk at `backend/storage/app/private` and are bind-mounted into the API containers, so they survive rebuilds. On deploy, set `FILESYSTEM_DISK=s3` and point `DATABASE_URL` at RDS or another managed Postgres.

With `APP_DEBUG=true`, OTP request responses include `debug_code` and the API still queues the login email. Mail failures are logged; the OTP request still succeeds.

If `PAYSTACK_SECRET_KEY` is empty, funding uses the local mock checkout at `/api/mock/checkout/{reference}`.

### Email

The app sends branded HTML mail for welcome, login OTP, funding, transfers, withdrawals, and KYC.

- Set `MAIL_MAILER=resend` and `RESEND_API_KEY` in `backend/.env` to deliver through Resend.
- Local `MAIL_FROM_ADDRESS=onboarding@resend.dev` can send only to the Resend account email and Resend test inboxes. Other recipients need a verified domain.
- If the key is missing, keep `MAIL_MAILER=log`. Compose then writes mail to the API/worker logs. Mailpit stays available if you point a custom transport at it.

## Local processes without Compose

Start the MacBook Postgres, then:

```bash
cd backend
docker compose up -d redis mailpit
go run . migrate --force
go run . db:seed
go run .
go run . queue:work
go run . schedule:work
```

```bash
cd web
npm install
npm run dev
```

```bash
cd app
flutter run
```

Android emulator API base: `http://10.0.2.2:8080/api`. iOS simulator, macOS, and Windows: `http://127.0.0.1:8080/api`. Point Flutter at Laravel Cloud with `--dart-define=API_BASE=https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api`.

## Tests

```bash
cd backend && go test ./tests/feature
cd web && npm run build
cd app && flutter test
```

Backend tests use the database from `DATABASE_URL` and Laravel's numbered test databases. Do not run `RefreshDatabase` against the live Supabase project. CI still starts an ephemeral Postgres service.

Local k6 results are in [load/REPORT.md](load/REPORT.md). Live production checks are in [load/LIVE-REPORT.md](load/LIVE-REPORT.md).

## Docs

- [Architecture](docs/architecture.md)
- [Database schema](docs/database-schema.md)
- [Transaction lifecycle](docs/transaction-lifecycle.md)
- [Locking strategy](docs/locking.md)
- [AWS deploy plan](docs/deploy-aws.md)
- [Cloudflare Nuxt hosting plan](docs/deploy-cloudflare.md)
- [Laravel Cloud deploy plan](docs/deploy-laravel-cloud.md)
- [Linode deploy plan](docs/deploy-linode.md)
- [DigitalOcean deploy plan](docs/deploy-digitalocean.md)
- [Trade-offs](docs/trade-offs.md)
- [Flutter setup](docs/flutter-setup.md)
- [Windows, GitHub, and LinkedIn](docs/windows-github-linkedin.md)
- [Backend README](backend/README.md)
- [Web README](web/README.md)
- [Flutter README](app/README.md)
