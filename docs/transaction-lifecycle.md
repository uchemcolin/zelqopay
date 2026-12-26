# Transaction lifecycle

Money stays in kobo. Each movement writes a `transactions` row and balanced `ledger_entries`. Corrections are new rows.

## Funding

`initiated -> pending -> success | failed | expired`

- User starts funding. The API stores an `initiated` row, then asks Paystack or the mock provider for a checkout URL and moves the row to `pending`.
- A signed webhook is stored once per provider event id and processed on the queue.
- `charge.success` credits the wallet once: debit `paystack_clearing`, credit the user wallet.
- Replay of the same event id is ignored.
- `charge.failed` marks the funding `failed` and does not credit.
- The scheduler expires `pending` funding after the configured TTL.

Recovery: retry a pending or failed funding from admin, or wait for a later webhook. Expired funding needs a new request.

## Transfer

`completed` after one database transaction, or a full rollback.

- Requires an idempotency key.
- Locks both ledger accounts in UUID order.
- Rejects self-transfer, non-positive amounts, and insufficient funds.
- Replay of the same key returns the original transfer.

Recovery: a failed transfer leaves no partial debit. Retry with the same idempotency key.

## Withdrawal

`pending -> success | failed | reversed`

- Requires verified KYC, a saved bank account, and an idempotency key.
- Debits the wallet and credits `payout_clearing` before the provider payout.
- Mock payouts complete immediately.
- If the payout fails after the debit, ZelqoPay writes a reversal that credits the wallet and debits `payout_clearing`.

Recovery: admin retry re-sends the payout. Admin reverse writes compensating ledger entries and an audit row.

## Reversal

A reversal never updates or deletes ledger lines. It posts the opposite directions against the original accounts and marks the original transaction `reversed`.
