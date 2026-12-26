# ZelqoPay database schema

PostgreSQL is the source of truth. Every application table uses a **UUID v7** primary key named `id`. Every foreign key that points at those rows is also UUID v7. Money is stored as `bigint` kobo. Wallet balances are derived from the ledger.

This document is the schema contract for migrations in `backend/database/migrations`.

## Conventions

| Rule | Detail |
| --- | --- |
| Engine | PostgreSQL 16+ on the MacBook locally, RDS or another managed Postgres in deployment |
| Primary keys | `id uuid PRIMARY KEY` |
| Foreign keys | `uuid`, referencing the parent `id` |
| Public API IDs | The same UUID v7 `id`. There is no second public identifier. |
| Generation | Laravel Go generates a time-ordered UUID v7 when the model `ID` is `uuid.UUID` and the value is zero. Raw SQL inserts must supply `uuid.NewV7()`. |
| Money | `amount_kobo bigint NOT NULL CHECK (amount_kobo > 0)` on movement rows. Never `float` / `double`. |
| Currency | `char(3) NOT NULL DEFAULT 'NGN'` |
| Time | `timestamptz NOT NULL` in UTC |
| JSON | `jsonb` |
| Soft delete | Not used. Ledger and audit rows are never deleted. |
| Laravel internals | Framework tables (`migrations`, queue tables) keep the shape Laravel Go creates, except any `id` / foreign key columns we own are UUID v7. |

UUID v7 is time-ordered, so B-tree indexes stay append-friendly while remaining non-sequential to clients.

```sql
-- Example primary key used on every application table
id uuid PRIMARY KEY DEFAULT uuidv7()
```

## Entity relationship overview

```mermaid
erDiagram
  users ||--o| wallets : owns
  users ||--o{ api_tokens : has
  users ||--o{ email_otp_challenges : requests
  users ||--o{ kyc_submissions : submits
  users ||--o{ bank_accounts : saves
  users ||--o{ notifications : receives
  wallets ||--|| ledger_accounts : maps
  users ||--o{ transactions : initiates
  transactions ||--|{ ledger_entries : posts
  ledger_accounts ||--o{ ledger_entries : holds
  transactions ||--o{ payment_provider_events : settles
  reconciliation_runs ||--o{ reconciliation_discrepancies : finds
  settlement_reports ||--o{ settlement_lines : contains
  users ||--o{ audit_logs : actor
```

## Auth and identity

### `users`

Wallet holders and admins. Registration requires email or phone plus a password. Login accepts **password or email OTP**.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `firstname` | `text NOT NULL` | Given name |
| `middlename` | `text` | Optional middle name |
| `lastname` | `text NOT NULL` | Family name |
| `email` | `citext` | Unique when present |
| `phone` | `text` | Unique when present. Stored as E.164. Input may be international with `+` or Nigerian local without `+`. |
| `email_verified_at` | `timestamptz` | Set by email verification or successful login OTP |
| `password` | `text NOT NULL` | bcrypt or argon2 hash |
| `remember_token` | `text` | Laravel Go default, unused by the API |
| `role` | `text NOT NULL` | `user` \| `admin` |
| `kyc_status` | `text NOT NULL` | `unverified` \| `pending` \| `verified` \| `rejected` |
| `status` | `text NOT NULL` | `active` \| `suspended` |
| `created_at` | `timestamptz NOT NULL` | |
| `updated_at` | `timestamptz NOT NULL` | |

Checks:

- At least one of `email` or `phone` is present.
- `role`, `kyc_status`, and `status` are closed enums.

Indexes: unique `email`, unique `phone`, index `kyc_status`, index `role`, index `status`, `(created_at, id)`, `pg_trgm` on `firstname`, `middlename`, `lastname`, `email`, and `phone`.

A wallet and a user ledger account are created in the same transaction as registration.

### `api_tokens`

Bearer tokens for Nuxt and Flutter. The raw token is shown once. Only the SHA-256 hash is stored.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `user_id` | `uuid NOT NULL` FK → `users.id` | |
| `token_hash` | `char(64) NOT NULL UNIQUE` | SHA-256 hex |
| `name` | `text NOT NULL` | `nuxt`, `flutter-ios`, `flutter-android`, `flutter-macos`, `flutter-windows` |
| `last_used_at` | `timestamptz` | |
| `expires_at` | `timestamptz` | Null means no expiry until revoked |
| `revoked_at` | `timestamptz` | |
| `created_at` | `timestamptz NOT NULL` | |

Indexes: unique `token_hash`, `user_id`, partial `token_hash` where `revoked_at` is null.

### `email_otp_challenges`

One-time codes for passwordless login and email verification.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `user_id` | `uuid` FK → `users.id` | Null when the email is unknown, so request responses stay generic |
| `email` | `citext NOT NULL` | |
| `purpose` | `text NOT NULL` | `login` \| `verify_email` |
| `code_hash` | `char(64) NOT NULL` | SHA-256 of the 6-digit code plus server pepper |
| `expires_at` | `timestamptz NOT NULL` | Created + 10 minutes |
| `consumed_at` | `timestamptz` | Set on successful verify |
| `attempt_count` | `int NOT NULL DEFAULT 0` | |
| `max_attempts` | `int NOT NULL DEFAULT 5` | |
| `request_ip` | `inet` | |
| `created_at` | `timestamptz NOT NULL` | |

OTP login:

1. `POST /api/auth/otp/request` with email. Always return a generic success.
2. If the user exists and is active, enqueue mail with a 6-digit code.
3. `POST /api/auth/otp/verify` with email + code.
4. Reject expired, consumed, or over-attempt challenges.
5. On success, consume the challenge, set `email_verified_at` if empty, issue an `api_tokens` row.
6. Rate-limit request and verify per email and IP.

Indexes: `(email, purpose)`, partial `(email, purpose, created_at DESC)` where `consumed_at` is null.

Password login remains `POST /api/auth/login`.

## Ledger and wallets

User wallets are **liability** accounts: a credit increases what ZelqoPay owes the user. System accounts are **asset / clearing** accounts.

### `ledger_accounts`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `code` | `text NOT NULL UNIQUE` | `wallet:{user_id}` or `paystack_clearing` or `payout_clearing` |
| `name` | `text NOT NULL` | |
| `owner_type` | `text NOT NULL` | `user_wallet` \| `system` |
| `user_id` | `uuid` FK → `users.id` | Required for `user_wallet`, unique |
| `currency` | `char(3) NOT NULL` | `NGN` |
| `normal_balance` | `text NOT NULL` | `credit` for user wallets, `debit` for clearing |
| `cached_balance_kobo` | `bigint` | Optional performance cache, never the source of truth |
| `cached_at` | `timestamptz` | |
| `created_at` | `timestamptz NOT NULL` | |

Seed system accounts at migrate/seed time:

- `paystack_clearing`
- `payout_clearing`

### `wallets`

BRD wallet entity. One wallet per user. No mutable balance column is the source of truth.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `user_id` | `uuid NOT NULL UNIQUE` FK → `users.id` | |
| `ledger_account_id` | `uuid NOT NULL UNIQUE` FK → `ledger_accounts.id` | |
| `currency` | `char(3) NOT NULL` | `NGN` |
| `created_at` | `timestamptz NOT NULL` | |

Displayed balance:

```sql
SELECT COALESCE(SUM(CASE WHEN direction = 'credit' THEN amount_kobo ELSE 0 END), 0)
     - COALESCE(SUM(CASE WHEN direction = 'debit'  THEN amount_kobo ELSE 0 END), 0)
FROM ledger_entries
WHERE ledger_account_id = :wallet_account_id;
```

If `cached_balance_kobo` is present, wallet reads use that cache. Money movement still recomputes the sum after row locks. Reconciliation rebuilds the cache from this query and flags drift.

Indexes: covering `(ledger_account_id) INCLUDE (direction, amount_kobo)` in addition to `(ledger_account_id, id)`.

### `transactions`

Business movement header. Ledger lines hang off this row.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `type` | `text NOT NULL` | `funding` \| `transfer` \| `withdrawal` \| `reversal` |
| `status` | `text NOT NULL` | See state machines below |
| `amount_kobo` | `bigint NOT NULL` | Positive |
| `currency` | `char(3) NOT NULL` | `NGN` |
| `reference` | `text NOT NULL UNIQUE` | Internal ZelqoPay reference |
| `idempotency_key` | `text` | Required for transfer, funding, withdrawal |
| `initiator_user_id` | `uuid` FK → `users.id` | Null for system reversals if needed |
| `counterparty_user_id` | `uuid` FK → `users.id` | Transfer receiver |
| `wallet_id` | `uuid` FK → `wallets.id` | Primary wallet affected |
| `provider` | `text` | `paystack` \| `mock` |
| `provider_reference` | `text` | Unique when present |
| `failure_reason` | `text` | |
| `reversed_transaction_id` | `uuid` FK → `transactions.id` | Set on reversal rows |
| `metadata` | `jsonb NOT NULL DEFAULT '{}'` | Bank snapshot, checkout URL, etc. |
| `expires_at` | `timestamptz` | Funding TTL |
| `created_at` | `timestamptz NOT NULL` | |
| `updated_at` | `timestamptz NOT NULL` | Status changes only. Amount never changes. |

Idempotency: unique `(initiator_user_id, type, idempotency_key)` where `idempotency_key IS NOT NULL`.

Indexes: unique `reference`, unique `provider_reference`, `(status, type)`, `created_at`, `(initiator_user_id, created_at, id)`, `(counterparty_user_id, created_at, id)`, `(type, status, created_at)`, `wallet_id`, `pg_trgm` on `reference`, partial `expires_at` for pending funding.

Status values:

- Funding: `initiated` → `pending` → `success` \| `failed` \| `expired`
- Transfer: `initiated` → `completed` \| `failed`
- Withdrawal: `pending` → `success` \| `failed` \| `reversed`
- Reversal: `completed`

### `ledger_entries`

Append-only double-entry lines. No `updated_at`. Application code never updates or deletes these rows.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `transaction_id` | `uuid NOT NULL` FK → `transactions.id` | |
| `ledger_account_id` | `uuid NOT NULL` FK → `ledger_accounts.id` | |
| `direction` | `text NOT NULL` | `debit` \| `credit` |
| `amount_kobo` | `bigint NOT NULL` | `> 0` |
| `currency` | `char(3) NOT NULL` | `NGN` |
| `created_at` | `timestamptz NOT NULL` | |

Indexes: `(ledger_account_id, id)`, `(transaction_id)`.

Invariants:

- Per `transaction_id`, `SUM(debit) = SUM(credit)`.
- Globally, total debits = total credits.
- Corrections are new compensating entries on a `reversal` transaction.

Posting examples for ₦1,000 (`100000` kobo):

Funding success:

- Debit `paystack_clearing` 100000
- Credit user wallet 100000

Transfer A → B:

- Debit A wallet 100000
- Credit B wallet 100000

Withdrawal debit:

- Debit user wallet 100000
- Credit `payout_clearing` 100000

Withdrawal payout failure:

- Debit `payout_clearing` 100000
- Credit user wallet 100000

Locking: inside one DB transaction, `SELECT … FOR UPDATE` wallet ledger accounts in ascending `id` order, recompute balance from entries, then insert transaction + entries.

## KYC and payout destinations

### `kyc_submissions`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `user_id` | `uuid NOT NULL` FK → `users.id` | |
| `status` | `text NOT NULL` | `pending` \| `verified` \| `rejected` |
| `document_type` | `text NOT NULL` | `national_id` \| `passport` \| `drivers_license` |
| `document_front_key` | `text NOT NULL` | Private object storage key |
| `document_back_key` | `text` | |
| `selfie_key` | `text` | |
| `reviewed_by` | `uuid` FK → `users.id` | Admin |
| `reviewed_at` | `timestamptz` | |
| `reason` | `text` | Required on reject |
| `created_at` | `timestamptz NOT NULL` | |
| `updated_at` | `timestamptz NOT NULL` | |

Submitting KYC moves `users.kyc_status` from `unverified` or `rejected` to `pending`. Documents are private and served only through signed URLs. Locally the object key is stored on Laravel's `local` disk under `storage/app/private`. Deployment stores the same key on S3.

Indexes: `(user_id, created_at, id)`, `(status, created_at, id)`, `document_type`.

### `bank_accounts`

Withdrawal destinations.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `user_id` | `uuid NOT NULL` FK → `users.id` | |
| `bank_code` | `text NOT NULL` | Paystack bank code |
| `account_number_encrypted` | `text NOT NULL` | Encrypted at rest |
| `account_last4` | `char(4) NOT NULL` | Display only |
| `account_name` | `text NOT NULL` | |
| `recipient_code` | `text` | Paystack transfer recipient |
| `is_default` | `boolean NOT NULL DEFAULT false` | |
| `created_at` | `timestamptz NOT NULL` | |
| `updated_at` | `timestamptz NOT NULL` | |

Indexes: `(user_id, created_at)`.

## Provider, notifications, audit

### `payment_provider_events`

Webhook inbox. Unique provider event IDs make replay safe.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `provider` | `text NOT NULL` | `paystack` \| `mock` |
| `event_id` | `text NOT NULL` | Provider event identifier |
| `event_type` | `text NOT NULL` | `charge.success`, `transfer.failed`, … |
| `transaction_id` | `uuid` FK → `transactions.id` | Filled when matched |
| `payload` | `jsonb NOT NULL` | Raw verified body |
| `signature_valid` | `boolean NOT NULL` | |
| `processed_at` | `timestamptz` | |
| `processing_error` | `text` | |
| `created_at` | `timestamptz NOT NULL` | |

Unique `(provider, event_id)`. Indexes: `transaction_id`, partial `created_at` where `processed_at` is null.

### `notifications`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `user_id` | `uuid NOT NULL` FK → `users.id` | |
| `type` | `text NOT NULL` | `funding_success`, `transfer_received`, `withdrawal_status`, `kyc_status`, `otp_login` |
| `payload` | `jsonb NOT NULL` | |
| `status` | `text NOT NULL` | `pending` \| `sent` \| `failed` |
| `attempts` | `int NOT NULL DEFAULT 0` | |
| `idempotency_key` | `text NOT NULL UNIQUE` | One send per business event |
| `sent_at` | `timestamptz` | |
| `created_at` | `timestamptz NOT NULL` | |
| `updated_at` | `timestamptz NOT NULL` | |

Indexes: unique `idempotency_key`, `(user_id, created_at, id)`, `(user_id, type, status)`.

### `audit_logs`

Append-only. No application update or delete.

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `actor_type` | `text NOT NULL` | `user` \| `admin` \| `system` |
| `actor_id` | `uuid` | User UUID when the actor is a person |
| `action` | `text NOT NULL` | `kyc.approved`, `admin.reversal`, `transfer.completed`, … |
| `target_type` | `text NOT NULL` | |
| `target_id` | `uuid` | |
| `before` | `jsonb` | |
| `after` | `jsonb` | |
| `correlation_id` | `uuid NOT NULL` | Request / job correlation, UUID v7 |
| `ip` | `inet` | |
| `created_at` | `timestamptz NOT NULL` | |

Indexes: `(target_type, target_id)`, `correlation_id`, `created_at`, `actor_id`, `(action, created_at, id)`, `pg_trgm` on `action`.

## Reconciliation

### `settlement_reports`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `provider` | `text NOT NULL` | |
| `report_date` | `date NOT NULL` | |
| `source` | `text NOT NULL` | `upload` \| `api` \| `fixture` |
| `ingested_at` | `timestamptz NOT NULL` | |
| `created_at` | `timestamptz NOT NULL` | |

Unique `(provider, report_date, source)`.

### `settlement_lines`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `report_id` | `uuid NOT NULL` FK → `settlement_reports.id` | |
| `provider_reference` | `text NOT NULL` | |
| `amount_kobo` | `bigint NOT NULL` | |
| `status` | `text NOT NULL` | Provider settlement status |
| `occurred_at` | `timestamptz` | |
| `created_at` | `timestamptz NOT NULL` | |

Indexes: `report_id`, `provider_reference`.

### `reconciliation_runs`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `trigger` | `text NOT NULL` | `schedule` \| `admin` |
| `triggered_by` | `uuid` FK → `users.id` | Admin when manual |
| `report_id` | `uuid` FK → `settlement_reports.id` | |
| `status` | `text NOT NULL` | `running` \| `completed` \| `failed` |
| `matched_count` | `int NOT NULL DEFAULT 0` | |
| `discrepancy_count` | `int NOT NULL DEFAULT 0` | |
| `summary` | `jsonb NOT NULL DEFAULT '{}'` | |
| `started_at` | `timestamptz NOT NULL` | |
| `finished_at` | `timestamptz` | |

Idempotent per report: a completed run for the same `report_id` is not duplicated.

Indexes: `(status, started_at, id)`, `report_id`.

### `reconciliation_discrepancies`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `run_id` | `uuid NOT NULL` FK → `reconciliation_runs.id` | |
| `type` | `text NOT NULL` | `missing_credit` \| `duplicate_credit` \| `amount_mismatch` \| `unmatched_provider_reference` |
| `transaction_id` | `uuid` FK → `transactions.id` | |
| `provider_reference` | `text` | |
| `expected_kobo` | `bigint` | |
| `actual_kobo` | `bigint` | |
| `details` | `jsonb NOT NULL DEFAULT '{}'` | |
| `created_at` | `timestamptz NOT NULL` | |

Indexes: `run_id`.

## Settings and framework tables

### `app_settings`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `uuid` PK | UUID v7 |
| `key` | `text NOT NULL UNIQUE` | `unverified_funding_limit_kobo`, `transfer_max_kobo`, `funding_ttl_seconds`, … |
| `value` | `jsonb NOT NULL` | |
| `updated_at` | `timestamptz NOT NULL` | |

### Laravel Go tables

Created by the framework and used as-is except where noted:

- `migrations`
- `jobs` / `failed_jobs` for the database queue driver. Local/dev uses Redis queues, but the tables still exist.
- Cache tables are unused because Redis is the cache and rate-limit store.

## State machines

### Funding

`initiated` → `pending` → `success` \| `failed` \| `expired`

- Provider call failure: `failed`, no credit
- Webhook success: credit wallet once
- Webhook failure: `failed`, no credit
- TTL elapsed: `expired`, no credit

### Transfer

`initiated` → `completed` \| `failed`

Atomic debit + credit, or full rollback.

### Withdrawal

`pending` → `success` \| `failed` \| `reversed`

Debit happens when the withdrawal is accepted. Payout failure writes a compensating reversal. Ambiguous payout stays `pending` and retries.

### KYC

`unverified` → `pending` → `verified` \| `rejected`  
`rejected` → `pending` on resubmit

## Integrity rules

1. Ledger entries and audit logs are append-only.
2. Balances are derived. Cache is optional and rebuildable.
3. Idempotency keys are unique per initiator and operation type.
4. Provider event IDs are unique per provider.
5. Self-transfer is rejected in application logic and by `initiator_user_id <> counterparty_user_id` on transfers.
6. Withdrawals and funding above the configured limit require `kyc_status = verified`.
7. All primary keys and foreign keys in application tables are UUID v7.

## Seed data

- Admin user
- Two KYC-verified users with wallets and opening ledger activity
- One unverified user
- System ledger accounts
- Default `app_settings`
