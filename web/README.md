# ZelqoPay web

Nuxt 4 wallet and admin console. One app serves signed-in users and, when the account role is `admin`, the `/admin` operations screens.

## Stack

- Nuxt 4
- Vue 3
- Tailwind CSS 4
- Cookie-backed API bearer token

Brand colours come from the ZelqoPay logo: canvas `#05070A`, navy `#081834`, green `#04AC4C`. Light and dark themes share those tokens.

## Features

- Password login and email OTP login
- Registration with `firstname`, optional `middlename`, and `lastname`
- Phone field accepts `+234...` or Nigerian `0803...`
- Wallet home with hide/show balance, fund, send, withdraw
- Activity list with search, type, status, date filters, applied chips, and pagination
- Inbox for notification history with filters and pagination
- KYC upload
- Admin tabs for users, transactions, KYC, audit, and reconciliation, each with filters and pagination
- Theme toggle in the header
- Mobile bottom navigation and a desktop top nav
- Request bar, page spinners, and busy buttons while the API is loading
- Readable error banners with retry for network, validation, session, and server failures

## Setup

```bash
npm install
npm run dev
```

The Nuxt dev server defaults to port 3000. Docker publishes the production build on http://localhost:3100.

Start the API against the MacBook Postgres first. KYC uploads go to the Laravel API, which stores them on the local disk in development and on S3 after deploy.

## API base

Browser calls use `NUXT_PUBLIC_API_BASE` (default `http://localhost:8080/api/v1`).

Inside Docker, SSR uses `NUXT_API_BASE=http://api:8000/api/v1` so the Nuxt server does not call `localhost` from inside the container.

## Demo login

- User: `ada@zelqopay.test` / `password`
- Admin: `admin@zelqopay.test` / `password`

Start the API first. The Compose file in `backend/` builds this app as the `web` service.

## Scripts

```bash
npm run dev
npm run build
npm run preview
npm run typecheck
```

## Pages

| Path | Purpose |
| --- | --- |
| `/login` | Password or OTP |
| `/register` | Open a wallet |
| `/` | Balance and recent activity |
| `/fund` | Paystack or mock checkout |
| `/transfer` | Send to email or phone |
| `/withdraw` | Save a bank account and cash out |
| `/history` | Paginated, filterable activity |
| `/notifications` | Paginated inbox |
| `/kyc` | Identity documents |
| `/admin` | Operations console |
