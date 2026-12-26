# Trade-offs

## Ledger vs mutable balance
A derived ledger is slower to read than a balance column, and it makes every movement auditable. Wallet reads use the rebuildable `cached_balance_kobo`. Transfers and withdrawals still sum ledger entries after locks, so the cache is never the source of truth for money movement.

## Local disk vs S3
Local development stores KYC files on Laravel's private disk and bind-mounts `backend/storage` into Compose so files survive rebuilds. Deployment sets `FILESYSTEM_DISK=s3`. The handler code stays the same.

## Host Postgres vs Compose Postgres
Local development uses the Postgres already installed on the MacBook. Deployment uses RDS or another managed Postgres. Compose runs Redis and the app processes only.

## Pessimistic locks vs optimistic versions
`FOR UPDATE` on ledger accounts is simple to reason about for a single-currency wallet. It can wait under contention. UUID lock ordering avoids deadlocks between two wallets.

## Queue webhooks vs inline credit
Persisting the event first and processing on the queue keeps the webhook fast and retryable. Local tests use the sync queue so a webhook credits before the response returns.

## Redis queue vs database, SQS, or RabbitMQ
The BRD allows Laravel queues, SQS, or RabbitMQ. Redis is already required for rate limits, locks, and cache, so it is also the queue. That keeps one broker for the first production size. Redis queue payloads are less durable than Postgres or SQS. Money movement is committed in Postgres first, and jobs can be retried from stored provider events, notifications, or withdrawals.

## Paystack vs mock
The mock signs webhooks with the same HMAC path, so Docker works without a Paystack dashboard. Sandbox keys switch the same code to the real API.

## UUID v7 vs bigint
UUID v7 ids are safe to expose and time-ordered for indexes. They are larger than bigint keys. Laravel Go queue tables keep the framework key type because the queue driver requires it.

## One Nuxt app vs separate admin
One app shares auth and brand tokens. Admin routes still fail closed on the API with 403.
