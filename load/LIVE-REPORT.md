# Live production test report

Date: 26 Dec 2026

This is the live follow-up to the local k6 report in [REPORT.md](REPORT.md). The live run stayed read-only: no transfers, funding, withdrawals, KYC uploads, or admin reversals.

## Targets

| Surface | URL |
| --- | --- |
| Web | https://zelqopay-web.zelqopay.workers.dev |
| API | https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud |
| API health | https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/up |

Seed accounts used: `ada@`, `chidi@`, `bisi@`, and `admin@` `zelqopay.test`.

Live rate limits stayed at the production defaults: 10 auth requests per minute, 60 reads per minute, 20 money requests per minute, 120 API requests per minute. `LOAD_TEST` was not enabled. The previous 100 VU wallet journey was not repeated against Laravel Cloud.

## Scope

What this pass covered:

- TLS certificates and HTTPS
- API health, version, and root
- CORS from the Cloudflare origin, and rejection of an unknown origin
- Auth: bad password, seed logins, unauthenticated 401, user 403 on admin
- Read-only wallet, history, inbox, KYC, and bank-account calls
- Admin users, transactions, KYC queue, audit, and reconciliation reads
- Paystack webhook rejection for a bad signature
- Live Nuxt page smoke in the browser
- k6 against the live API and the live frontend
- Local Flutter tests and a Nuxt production build

What this pass did not cover:

- Live Paystack checkout or a signed webhook credit
- Live Resend delivery
- Money movement on the live ledger
- A 100 VU or Grafana Cloud load run
- Backend `go test` on this MacBook, because local `DATABASE_URL` currently points at Supabase
- Windows Flutter, which cannot run on this MacBook

## Local build checks

| Check | Result |
| --- | --- |
| `flutter test` | 8 tests passed |
| `npm run build` in `web/` | Nuxt 4.7.1 Cloudflare production build completed |

## TLS

| Host | Certificate | Issuer | Valid |
| --- | --- | --- | --- |
| `zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud` | `CN=laravel.cloud` | Google Trust Services WE1 | 29 Nov 2026 to 27 Feb 2027 |
| `zelqopay-web.zelqopay.workers.dev` | `CN=zelqopay.workers.dev` | Let's Encrypt YE2 | 26 Dec 2026 to 26 Mar 2027 |

Both hosts completed a TLS handshake. The first automated TLS probe failed because that request omitted a User-Agent and Laravel Cloud returned 403. A follow-up `openssl s_client` check succeeded.

## Functional live checks

38 checks ran. 36 passed on the first pass. The two first-pass failures were rechecked:

| Check | First result | Recheck |
| --- | --- | --- |
| API TLS | Failed: request without User-Agent got 403 | Pass: certificate and handshake valid |
| Bad Paystack signature | Recorded HTTP 200 | Pass: HTTP 401 `invalid webhook signature` |

Ada’s live balance stayed `23490000` kobo (₦234,900.00) after the webhook probe.

### API

| Check | Result |
| --- | --- |
| `GET /up` | 200 in 1.8s |
| `GET /api/version` | 200, app `ZelqoPay`, Laravel Go `0.5.0`, 22.8s on a cold/slow call |
| `GET /` | 200, health `/up`, api `/api` |
| CORS preflight from the Cloudflare origin | 204, `Access-Control-Allow-Origin` matched the live web origin |
| CORS preflight from `https://evil.example` | 204, no allow-origin for that host |
| `GET /api/wallet` without a token | 401 |
| `GET /api/admin/users` without a token | 401 |
| Login with a wrong password | 401 |
| Ada, Chidi, Bisi, and admin password login | 200 |
| Ada `/me`, wallet, history, inbox, KYC, bank accounts | 200 |
| Ada `GET /api/admin/users` | 403 |
| Read rate-limit headers | `X-RateLimit-Limit=60` |
| Admin users filtered to `zelqopay.test` | 200, 4 seed accounts |
| Admin transactions | 200, total 4 |
| Admin KYC queue | 200, total 0 |
| Admin audit logs | 200, total 7 |
| Admin reconciliation | 200, total 0 |
| Paystack webhook with `x-paystack-signature: nope` | 401 after recheck |

Ada’s inbox still has 3 rows, all `failed`. Live mail delivery is still incomplete.

Some functional API calls were slow: Ada wallet 43s, KYC 37s, and several logins around 20s. Later k6 calls were much faster, so the slow samples look like cold starts or transient Laravel Cloud latency, not a steady 40s API.

### Frontend

Unauthenticated `GET` of `/`, `/login`, `/register`, `/history`, `/notifications`, `/kyc`, `/admin`, `/fund`, `/transfer`, and `/withdraw` all returned 200 HTML containing ZelqoPay. Several of those HTML fetches took 20–40s on the first pass; the later k6 frontend run was under 400ms.

Browser checks against the live Worker, signed in as the seed admin:

- Wallet home loaded Zelqo Admin, ₦0.00, Fund / Send / Withdraw
- Activity loaded the filter bar and an empty admin history
- Inbox loaded and showed no admin notifications
- Admin operations loaded, including the users list

## k6 live API smoke

Script: `load/live-smoke.js`

- Target: live Laravel Cloud API
- 1 VU, 30s
- Login once in `setup()`, then reuse the token
- Each iteration: `/me`, `/wallet`, `/transactions`
- Sleep 3.2s so the run stays under the 60 reads/minute limit
- No transfers

| Metric | Result |
| --- | --- |
| Requests | 22 |
| Failed requests | 0.00% |
| Checks | 22/22 passed |
| Iterations | 7 |
| Duration avg / med / p95 / max | 515ms / 530ms / 596ms / 751ms |
| Thresholds | failure rate under 5%, p95 under 2s, checks over 95%: all passed |

This is a live availability and latency smoke, not a capacity test.

## k6 live frontend smoke

Script: `load/live-frontend.js`

- Target: live Cloudflare Worker
- 1 VU, 20s
- Pages: `/`, `/login`, `/register`, `/history`, `/notifications`, `/kyc`, `/admin`
- Checks: HTTP 200, HTML content type, ZelqoPay brand text

| Metric | Result |
| --- | --- |
| Requests | 48 |
| Failed requests | 0.00% |
| Checks | 84/84 passed |
| Iterations | 4 |
| Duration avg / med / p95 / max | 223ms / 211ms / 275ms / 372ms |
| Thresholds | failure rate under 5%, p95 under 3s, checks over 95%: all passed |

The frontend smoke only fetched HTML. It did not drive a browser login under load. Nuxt still depends on the live API for wallet data after the page loads.

## Headers and residual findings

Observed on the live API JSON responses: `x-content-type-options: nosniff`, `x-frame-options: SAMEORIGIN`, rate-limit headers, `referrer-policy: strict-origin-when-cross-origin`.

Neither the API health response nor the Nuxt login response included `Strict-Transport-Security` in the captured headers. HTTPS itself worked.

Live inbox delivery is still `Failed`. Admin KYC and reconciliation queues were empty, matching the demo capture notes.

## Comparison with the local k6 report

| Run | Target | Load | Result |
| --- | --- | --- | --- |
| Local smoke, 25 Dec 2026 | `127.0.0.1:8081` | 5 VUs, 20s, `LOAD_TEST=true` | 1,404 requests, 0% fail, p95 213ms |
| Local wallet journey, 25 Dec 2026 | isolated local stack | ramp to 100 VUs, transfers | 14,804 requests, 0% fail, p95 1.4s |
| Live API smoke, 26 Dec 2026 | Laravel Cloud | 1 VU, 30s, read-only | 22 requests, 0% fail, p95 596ms |
| Live frontend smoke, 26 Dec 2026 | Cloudflare Worker | 1 VU, 20s, HTML only | 48 requests, 0% fail, p95 275ms |

The live numbers show the deployed API and Worker answering correctly at a low, production-safe rate. They do not replace the local 100 VU ledger run, and they do not prove Paystack, Resend, or thousands of concurrent users.

## How to rerun

```bash
k6 run load/live-smoke.js
k6 run load/live-frontend.js
```

Keep the live scripts at 1 VU. Do not point `load/wallet.js` at Laravel Cloud.
