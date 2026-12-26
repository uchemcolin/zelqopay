# Local k6 report

Date: 25 Dec 2026

Target: isolated API on `127.0.0.1:8081`, Postgres on `55432`, Redis on `6380`. Mail used the log mailer. `LOAD_TEST=true` raised rate limits. Supabase was not used.

Dataset: 2,000 verified load users, each funded with ₦100,000.

## Smoke

- 5 VUs, 20s
- 1,404 requests, 0% failed
- p95 213ms

## Wallet journey

Login, `/me`, wallet, history, and a ₦1 transfer every fourth iteration.

- Ramp to 100 VUs over 2 minutes
- 14,804 requests, 0% failed
- 3,474 journeys
- p95 1.4s, max 2.7s
- Thresholds passed: failure rate under 5%, p95 under 1.5s

The local stack held 100 concurrent virtual users on this MacBook. That is concurrent load, not millions of registered users. A Grafana Cloud k6 run is the path for much larger VU counts, and it needs a reachable API plus Cloud login.

## What this did not prove

- Nuxt SSR under load
- Live Paystack or Resend
- The current Supabase database
- Thousands of concurrent users on this laptop
