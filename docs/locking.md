# Locking strategy

Transfers, funding credits, withdrawals, and reversals run inside a PostgreSQL transaction.

1. Collect the ledger account ids involved.
2. Sort those UUIDs as strings so every request locks in the same order.
3. `SELECT id FROM ledger_accounts WHERE id = ? FOR UPDATE` for each account.
4. Read the derived balance from `ledger_entries`.
5. Write the transaction row and balanced ledger lines.
6. Commit, or roll back the whole unit.

`TransactionWithAttempts` retries deadlocks and lock wait timeouts.

Concurrent transfers from one wallet serialize on that wallet's ledger account row. The second request sees the committed balance and cannot overdraw.

Idempotency uses the unique key `(initiator_user_id, type, idempotency_key)`. A replay returns the original row instead of posting again.
