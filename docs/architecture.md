# ZelqoPay architecture

This is the master architecture document for ZelqoPay. It describes the running system, why the main pieces were chosen, how money stays correct, and how the same application can be deployed. Platform-specific hosting steps live in the deploy files linked at the end.

Related contracts:

- [Database schema](database-schema.md)
- [Transaction lifecycle](transaction-lifecycle.md)
- [Locking strategy](locking.md)
- [Trade-offs](trade-offs.md)
- [Flutter setup](flutter-setup.md)

## 1. Purpose

ZelqoPay is a single-currency NGN digital wallet. A user can register, prove identity, fund the wallet, send money to another ZelqoPay user, withdraw to a Nigerian bank account, and read history. An admin can inspect users and transactions, review KYC, reverse or retry money movement, and run reconciliation.

The business constraint is financial correctness under concurrency: no double spend, no lost funds, no duplicate provider credit, and an audit trail for sensitive actions.

## 2. Actors and clients

| Actor | Client | What they do |
| --- | --- | --- |
| Guest | Nuxt or Flutter | Register, password login, email OTP login |
| Wallet user | Nuxt or Flutter | Fund, send, withdraw, history, KYC, profile |
| Admin | Nuxt `/admin` | Users, transactions, KYC, audit, reconciliation |
| Paystack | HTTPS webhook | Signed funding and payout events |
| Operator | Compose, cloud consoles | Run API, worker, scheduler, Redis, database |

Nuxt is one application. Wallet routes and `/admin` share auth and brand tokens. Admin authorization is enforced on the API. Hiding a button in the UI is not access control.

Flutter is the native wallet for Android, iOS, macOS, and Windows. Flutter web and Linux are out of scope.

## 3. Runtime topology

```mermaid
flowchart LR
  Flutter[Flutter wallet] --> API[Laravel Go API]
  Nuxt[Nuxt wallet and admin] --> API
  API --> PG[(Postgres)]
  API --> Redis[(Redis)]
  API --> Disk[(Local disk or S3)]
  API --> Paystack[Paystack or mock]
  Paystack -->|signed webhook| API
  Worker[Queue worker] --> PG
  Worker --> Redis
  Worker --> Disk
  Scheduler[Scheduler] --> Redis
  API --> Mail[Resend or log mailer]
```

Processes:

| Process | Role |
| --- | --- |
| API | JSON API, auth, ledger writes, webhook intake, health `/up` |
| Worker | `queue:work` for provider events, mail, retries, reconciliation |
| Scheduler | `schedule:work` for funding expiry and daily reconciliation |
| Nuxt | SSR wallet and admin UI |
| Redis | Queue, cache, rate limits |
| Postgres | Source of truth |

Local Compose lives in `backend/docker-compose.yml`. It runs Redis, Mailpit, API, worker, scheduler, and Nuxt. Postgres and object storage stay outside Compose.

## 4. Environments

### Local Docker

- API: `http://localhost:8080`
- Nuxt: `http://localhost:3100`, or `3000`/`3001` when running `npm run dev`
- Redis: `localhost:6379`
- Database: Supabase pooler, or MacBook Postgres through `host.docker.internal`
- KYC files: `backend/storage/app/private`, bind-mounted into the API containers
- Mail: Resend when configured, otherwise the log mailer. Mailpit is available for a local inbox.

`DATABASE_URL` is for host processes. `DOCKER_DATABASE_URL` is for containers. Laravel Go accepts `postgres://` and `postgresql://`. The API rewrites `postgresql://` to `postgres://` and adds `sslmode=require` for Supabase or RDS hosts when SSL is missing.

### Intended production

AWS is the chosen deploy target:

- ECS Fargate for API, worker, scheduler, and optionally Nuxt
- Application Load Balancer and ACM TLS
- RDS Postgres
- ElastiCache Redis
- S3 for KYC
- Optional CloudWatch logs, metrics, and alarms

Nuxt can also be hosted on Cloudflare Pages/Workers while the API stays on AWS. Alternative full-stack hosts are Laravel Cloud, Linode, and DigitalOcean. Those are documented, not provisioned, in this repository.

## 5. Request path

```mermaid
sequenceDiagram
  participant Client
  participant API
  participant PG as Postgres
  participant Redis
  Client->>API: HTTPS JSON plus bearer token
  API->>Redis: rate limit
  API->>PG: auth, ledger, reads
  API-->>Client: JSON
```

- Browser clients send `Origin`. `HandleCORS` answers `/api/*` preflight from `CORS_ALLOWED_ORIGINS`.
- Native Flutter clients send no `Origin`, so CORS does not apply.
- Authenticated routes use `Authorization: Bearer <token>`. Tokens are stored as SHA-256 hashes. `last_used_at` is written at most every 5 minutes.
- Money writes require an `Idempotency-Key`.
- List endpoints paginate with `page` and `per_page` and return Laravel metadata: `data`, `current_page`, `last_page`, `per_page`, `total`.

Rate limits:

- Auth: 10 requests per minute
- Money writes: 20 requests per minute
- Reads: 60 requests per minute
- API group: 120 requests per minute

Limits are Redis-backed. Excess traffic returns 429.

## 6. Identity and auth

Users store `firstname`, optional `middlename`, and `lastname`. Email and phone are unique when present. Phone accepts an international number with `+`, or a Nigerian number without `+`. Nigerian local numbers are stored as `+234...`.

Login options:

- Password with email or phone
- Email OTP: 6 digits, hashed, 10 minute expiry, 5 attempts

Registration and login issue a bearer token. Flutter keeps it in secure storage. Nuxt keeps it in a cookie on the Nuxt origin and sends it as a bearer token to the API.

## 7. Money model

Money is `int64` kobo. The ledger is double-entry. A wallet balance is `sum(credits) - sum(debits)`. Reads may use rebuildable `cached_balance_kobo`. Transfers and withdrawals recompute the ledger sum after `FOR UPDATE` locks, so the cache is never the authority for a debit.

Application ids are UUID v7. Framework queue tables keep Laravel Go's own key shape.

Every movement writes a `transactions` row and balanced `ledger_entries`. Corrections are new rows. See [transaction-lifecycle.md](transaction-lifecycle.md).

### Funding

`initiated -> pending -> success | failed | expired`

The API stores the funding row, asks Paystack or the mock provider for a checkout URL, then waits for a signed webhook. The webhook is stored once per provider event id and processed on the queue. Replay of the same event id does not credit again.

### Transfer

One database transaction, or a full rollback. Both ledger accounts lock in UUID order. Self-transfer, non-positive amounts, and insufficient funds are rejected. A replay of the same idempotency key returns the original transfer.

### Withdrawal

`pending -> success | failed | reversed`

Requires verified KYC, a saved bank account, and an idempotency key. The wallet is debited into `payout_clearing` before the provider payout. A failed payout writes a reversal.

### Locking

See [locking.md](locking.md). Concurrent transfers from one wallet serialize on that wallet's ledger account row.

## 8. KYC and files

KYC documents go through Laravel's filesystem API.

- Local and Docker: `FILESYSTEM_DISK=local`, files in `storage/app/private/kyc`
- Deploy: `FILESYSTEM_DISK=s3`

Private files are never public. `GET /api/kyc/document?key=` returns a short-lived signed URL from the active disk. Admin review is asynchronous in the sense that the user can leave after upload; the review itself is an admin API action that writes KYC state and an audit row.

## 9. Why Redis is the queue

The BRD allows Laravel queues on a database or Redis driver, Amazon SQS, or RabbitMQ. ZelqoPay uses Redis.

Redis is already required for:

- rate limiting
- cache
- locks

Using Redis as the queue means one broker covers queue, limiter, and cache. Laravel Go already speaks that driver. The worker and scheduler stay ordinary Compose or ECS services. There is no second cluster to operate for the first production size.

What Redis gives the jobs:

- retries with backoff
- delayed and scheduled work
- a failed-job table for poison messages
- a fast webhook path: persist the event, return 200, credit on the worker

The trade-off is durability. Redis is not as durable as Postgres or SQS for queue payloads. That is acceptable here because money movement is committed in Postgres first. A lost or retried job can be replayed from the stored provider event, notification row, or withdrawal row. Tests use the sync queue so a webhook credits before the response returns.

Rejected for this size:

- Database queue: simpler durability, but slower under webhook and notification bursts, and it puts queue chatter on the ledger database.
- SQS: stronger managed durability, extra AWS coupling, and a second system beside the Redis the app already needs.
- RabbitMQ: capable, but another broker to run, patch, and monitor.

At 10x webhook volume, SQS or a dedicated Redis queue cluster would be the first queue change. The job handlers would stay the same.

## 10. Jobs and schedule

Registered jobs:

| Job | Trigger | Work |
| --- | --- | --- |
| `ProcessProviderEventJob` | Paystack or mock webhook | Credit funding or settle payout once |
| `DeliverNotificationJob` | Money or KYC event | In-app notification and email |
| `RetryWithdrawalJob` | Admin retry | Re-send a payout |
| `ExpireFundingJob` | Scheduler, every minute | Expire stale pending funding |
| `RunReconciliationJob` | Scheduler, daily, or admin | Compare settlements and record discrepancies |

The API persists the business row first, then dispatches. If the worker is down, the row remains and the job can be retried. Failed jobs stay visible in the failed-job table.

## 11. Admin, audit, reconciliation

Admin routes live under `/api/admin` and require an admin token. Non-admin tokens receive 403.

Admin can:

- list and filter users and transactions
- reverse or retry a transaction
- approve or reject KYC
- read audit logs
- ingest a settlement report and run reconciliation

Audit rows record actor, action, target, and before/after state. Reconciliation loads settlement matches with one `WHERE IN` instead of one query per line.

## 12. Data stores and indexes

Postgres is the source of truth. Production indexes cover wallet history, notification inbox, KYC queues, token hash lookup, bank accounts, pending funding expiry, settlement matching, and trigram search for admin filters. See [database-schema.md](database-schema.md).

`DB_MAX_CONNECTIONS` defaults to 15 per process. API, worker, and scheduler pools must stay under the server `max_connections`.

## 13. Mail

Branded HTML mail covers welcome, login OTP, funding, transfers, withdrawals, and KYC. `MAIL_MAILER=resend` with `RESEND_API_KEY` delivers through Resend. Tests force the log mailer.

## 14. Deployment overview

Live deploy is not part of the local pass. The intended production shape is:

1. Build the Laravel Go image and the Nuxt image.
2. Run API, worker, and scheduler as separate services from the same API image.
3. Put TLS on a load balancer.
4. Point `DATABASE_URL` at managed Postgres with SSL.
5. Point `REDIS_URL` at managed Redis.
6. Set `FILESYSTEM_DISK=s3`.
7. Set `CORS_ALLOWED_ORIGINS` to the Nuxt origin, whether that origin is AWS or Cloudflare.
8. Point Paystack webhooks at `https://api.example.com/api/webhooks/paystack`.
9. Enable host autoscaling for API, worker, and Nuxt. Keep the scheduler at one replica.

Platform plans:

- [AWS](deploy-aws.md) — chosen path: ECS Fargate, ALB, RDS, ElastiCache, S3, optional CloudWatch
- [Cloudflare](deploy-cloudflare.md) — Nuxt hosting in front of the AWS API
- [Laravel Cloud](deploy-laravel-cloud.md)
- [Linode](deploy-linode.md)
- [DigitalOcean](deploy-digitalocean.md)

## 15. Operability

- Health: `GET /up`
- Compose API healthcheck uses that route
- Logs go to stderr in containers
- 429 responses include rate-limit headers
- Failed queue jobs are retained for retry
- Local storage survives container rebuilds because Compose bind-mounts `backend/storage`

## 16. BRD architectural challenge

### What did you choose?

Laravel Go API, Postgres ledger, Redis for queue/cache/rate limits, Nuxt wallet and admin, Flutter native wallets, Paystack with a local mock, local disk then S3, AWS as the deploy target.

### Why?

Postgres transactions and row locks are the right tool for a ledger. Redis is already required, so it is also the queue. Nuxt covers web and admin in one app. Flutter covers the native wallets. AWS matches the later RDS and S3 decisions and gives Fargate, ALB, and managed data stores.

### What alternatives were rejected?

- Mutable balance column as the source of truth
- Inline webhook credit
- Database, SQS, or RabbitMQ queues for the first production size
- Compose-hosted Postgres in production
- Separate admin frontend
- Float money

### What were the trade-offs?

See [trade-offs.md](trade-offs.md). The important ones: ledger reads cost more than a balance column; Redis queues are less durable than SQS; pessimistic locks can wait under contention; UUID v7 keys are larger than bigint.

### What happens when something fails?

- Transfer failure rolls back the whole unit
- Duplicate webhook is ignored by provider event id
- Failed payout writes a reversal
- Worker downtime leaves durable rows that can be retried
- Rate limit excess returns 429
- KYC files stay private; signed URLs expire

### What would you change at 10x scale?

- Read replicas for history and admin lists
- SQS or a dedicated Redis queue cluster
- Separate notification workers
- Stronger Redis persistence or Multi-AZ ElastiCache
- CloudFront or Cloudflare in front of Nuxt
- Partition or archive old ledger and audit rows
- Per-tenant connection pooling and tighter pool budgets
- Host autoscaling on API CPU and request count, worker CPU or queue depth, and Nuxt CPU. The scheduler stays at one replica so expiry and reconciliation do not run twice. See the platform deploy plans.
