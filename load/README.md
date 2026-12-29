# ZelqoPay k6 load tests

These scripts hit the Laravel Go API. Nuxt is a client of that API, so the heavy load stays on `/api/v1`.

Do not run the local wallet journey against Supabase or the live Laravel Cloud API. Use a dedicated local database for that run.

## Local

```bash
# isolated Postgres for load tests only
docker run -d --name zelqopay-load-postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=zelqopay_load \
  -p 55432:5432 \
  postgres:16-alpine

# API on 8081 with log mail and raised rate limits
# then:
k6 run load/smoke.js
k6 run --vus 50 --duration 1m load/wallet.js
```

`LOAD_TEST=true` raises API rate limits so the run measures the wallet, not 429s.

Local results: [REPORT.md](REPORT.md).

## Live production

The live API keeps the default rate limits: 10 auth requests per minute, 60 reads per minute, 120 API requests per minute. The live scripts log in once, reuse the token, stay at 1 VU, and do not transfer, fund, or withdraw.

```bash
k6 run load/live-smoke.js
k6 run load/live-frontend.js
```

Live results: [LIVE-REPORT.md](LIVE-REPORT.md).

## Grafana Cloud

Local k6 can push this MacBook into the hundreds or low thousands of virtual users. Millions of concurrent users need Grafana Cloud k6:

```bash
k6 cloud login --token "$K6_CLOUD_API_TOKEN" --stack "$K6_CLOUD_STACK"
k6 cloud run load/wallet.js
```

That Cloud run still needs a reachable API. Do not point it at the laptop Supabase stack or at production.
