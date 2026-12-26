================================================================================
BUSINESS REQUIREMENTS DOCUMENT (BRD)
ZelqoPay - PRODUCTION-GRADE FINTECH PLATFORM (DIGITAL WALLET)
Version: 1.3
Status: Build-ready specification
Stack Note: Laravel Go (official Laravel team Go framework) + Laravel queues /
           Amazon SQS / RabbitMQ + Nuxt administration dashboard
================================================================================

1. DOCUMENT PURPOSE
--------------------------------------------------------------------------------
This BRD is the authoritative specification for ZelqoPay, the digital wallet
platform (Project 1 of the Senior Engineering Development Roadmap). It defines
what must be built, why, for whom, under what constraints, and how acceptance
is proven. It is detailed enough to build from - every requirement is concrete,
testable, and traceable to an acceptance criterion.

Technical design (schema, framework internals, deployment topology) is separate;
this BRD fixes the business and correctness requirements those must satisfy.


2. BACKGROUND & BUSINESS CONTEXT
--------------------------------------------------------------------------------
Business problem:
Users need a secure, reliable digital wallet called ZelqoPay to hold funds,
move money between each other, and interact with external payment providers -
with zero tolerance for lost funds, double spending, or inconsistent balances.

Programme context:
ZelqoPay is the vehicle to demonstrate senior backend engineering and systems
design: double-entry ledger, idempotency, concurrency control, transaction
consistency, retries, reconciliation, auditability, rate limiting.

Business driver:
Financial correctness under concurrency. Every movement accounted for, every
failure recoverable, every sensitive action auditable.


3. BUSINESS OBJECTIVES
--------------------------------------------------------------------------------
BO-01  Provide a working digital wallet (ZelqoPay)
       Users can register, verify, fund, transfer, withdraw, view history.

BO-02  Guarantee financial correctness
       No double spend; ledger always balances; no lost or duplicated funds.

BO-03  Integrate safely with payment providers
       Duplicate callbacks never double-credit.

BO-04  Provide operational control
       Admins can inspect, retry, reverse, reconcile.

BO-05  Provide auditability
       Every sensitive action traceable to actor, time, target, state.

BO-06  Protect against abuse
       Money and auth endpoints rate-limited.

BO-07  Demonstrate senior competency
       Tests, documentation, deployed operation, trade-off reasoning.


4. STAKEHOLDERS
--------------------------------------------------------------------------------
End users              Secure, correct, fast money movement on ZelqoPay;
                       accurate history.
Admin / operations     Visibility, control, dispute resolution, reversals.
Payment provider       Correct callback handling; reconciliation.
Compliance / audit     KYC state, immutable audit trail.
Engineering reviewers  Correctness evidence, concurrency safety, trade-offs.


5. SCOPE
--------------------------------------------------------------------------------
5.1 IN SCOPE - FUNCTIONAL
- User registration and authentication
- KYC workflow (identity verification states)
- Wallet creation and ledger-derived balance
- Wallet funding via payment provider
- Transfers between users
- Withdrawals
- Transaction history
- Payment provider integration (initiation + verified webhooks)
- Admin transaction management (inspect, retry, reverse)
- Notifications (funding, transfer, withdrawal, KYC status)
- Financial reconciliation
- Audit logging
- API rate limiting

5.2 IN SCOPE - PLATFORM
- Flutter mobile application (ZelqoPay client)
- Nuxt administration dashboard
- Backend service: Laravel Go (official Laravel team Go framework)
  - Laravel Go provides routing, validation, models, queues, workflows,
    mail, and Inertia on Go's net/http and goroutines 
  - Laravel Go is in beta 
  - Laravel Go requires Go 1.27 or later 
- PostgreSQL (source of truth)
- Redis (rate limiting, locks, cache)
- Async jobs: Laravel queues OR Amazon SQS OR RabbitMQ
  - Laravel queues provide a unified API across database, Redis, Amazon SQS,
    and Laravel Cloud managed queues 
  - Amazon SQS driver requires aws/aws-sdk-php ~3.0 
  - RabbitMQ driver available via community package
    (vladimir-yuldashev/laravel-queue-rabbitmq) 
- Docker (local + deployment packaging)

5.3 OUT OF SCOPE
- Multi-currency, card issuing, loans, interest, investments
- Social login, advanced profile features
- Multi-wallet per user
- Outbound webhooks to third parties
- Legal / regulatory licensing implementation
  (KYC is modelled as a workflow, not a compliance regime)


6. ACTORS & ROLES
--------------------------------------------------------------------------------
Guest              Unauthenticated visitor on ZelqoPay.
                   Capabilities: register, log in.

User               Authenticated ZelqoPay wallet holder.
                   Capabilities: view wallet, fund, transfer, withdraw,
                   view history, submit KYC, view notifications.

Verified User      User with KYC status "verified".
                   Capabilities: all user capabilities plus withdrawals
                   and funding above configured limit.

Admin              Operations staff (uses Nuxt admin dashboard).
                   Capabilities: list/inspect transactions and ledger,
                   retry failed jobs, reverse transactions, view audit log,
                   trigger reconciliation.

System worker      Background process.
                   Capabilities: process webhooks, send notifications,
                   run reconciliation, retry jobs.

Payment Provider   External system.
                   Capabilities: send signed webhook callbacks;
                   provide settlement reports.


7. FUNCTIONAL REQUIREMENTS
--------------------------------------------------------------------------------
Priority: MUST / SHOULD

7.1 USER REGISTRATION & AUTHENTICATION
FR-01  MUST    Users register with email or phone and password.
               Password stored hashed (bcrypt or argon2).
FR-02  MUST    Email/phone uniqueness enforced. Duplicate registration
               rejected with clear error.
FR-03  MUST    Users log in and receive a session token (JWT or session).
FR-04  MUST    Protected endpoints reject unauthenticated requests (401).
FR-05  MUST    Auth endpoints (register, login) are rate-limited.
FR-06  SHOULD  Email verification on registration.

7.2 KYC WORKFLOW
FR-07  MUST    Each user has a KYC status:
               unverified | pending | verified | rejected.
FR-08  MUST    User can submit identity documents; documents stored in
               private storage, accessed only via signed URLs.
FR-09  MUST    Submitting KYC moves status unverified -> pending.
FR-10  MUST    KYC review (approve/reject) performed by admin (via Nuxt
               dashboard) or async worker; transitions recorded with actor,
               timestamp, reason.
FR-11  MUST    Rejected KYC can be resubmitted (back to pending).
FR-12  MUST    Withdrawals and funding above a configurable limit require
               verified status; otherwise rejected with clear reason.
FR-13  SHOULD  KYC review processed asynchronously via queue.

7.3 WALLET CREATION & BALANCE
FR-14  MUST    A wallet is created for each user on registration
               (or lazily on first funding).
FR-15  MUST    Wallet balance is derived from the ledger
               (sum of credits minus sum of debits).
               No single mutable balance column is the source of truth.
FR-16  MUST    Every money movement writes balanced debit and credit
               ledger entries (double-entry).
FR-17  MUST    Ledger invariant holds: per transaction,
               sum(debits) = sum(credits); globally, total debits = total credits.
FR-18  MUST    Ledger entries are immutable (append-only).
               Corrections are new entries, never updates or deletes.
FR-19  SHOULD  A cached balance may exist for performance but must be
               rebuildable from the ledger and reconciled against it.

7.4 WALLET FUNDING
FR-20  MUST    User initiates a funding request specifying amount;
               system creates a funding transaction in state "initiated".
FR-21  MUST    System calls the payment provider to initiate payment;
               state moves to "pending".
FR-22  MUST    Provider sends a webhook callback on payment outcome;
               system verifies the webhook signature before processing.
FR-23  MUST    On confirmed success, the wallet is credited exactly once -
               replaying the same webhook does not credit again
               (idempotency by provider reference/event ID).
FR-24  MUST    Webhook processing is asynchronous (queued) and retried on
               failure with backoff.
FR-25  MUST    Funding state tracked:
               initiated -> pending -> success | failed | expired.
FR-26  MUST    Failed or expired funding does not credit the wallet.
FR-27  SHOULD  Duplicate webhook deliveries are detected and ignored safely.

7.5 TRANSFERS BETWEEN USERS
FR-28  MUST    User A transfers to User B. Sender debited and receiver credited
               atomically (single DB transaction).
FR-29  MUST    Transfer requires an idempotency key. Replaying the same key
               returns the original result and does not create a second transfer.
FR-30  MUST    Insufficient funds rejected with clear error; no partial debit.
FR-31  MUST    Concurrent transfers from the same wallet cannot overdraw it
               (row locking or optimistic concurrency).
FR-32  MUST    Transfer, ledger entries, and status record written in one
               database transaction; failure rolls back all.
FR-33  MUST    Transfer state tracked: initiated -> completed | failed.
FR-34  MUST    Self-transfer (A to A) rejected.
FR-35  MUST    Transfer amount must be positive and within configured limits.
FR-36  SHOULD  Transfer to non-existent or unverified recipient rejected
               with clear reason.

7.6 WITHDRAWALS
FR-37  MUST    Verified user requests withdrawal to a bank account;
               wallet debited and payout initiated.
FR-38  MUST    Withdrawal state tracked:
               pending -> success | failed | reversed.
FR-39  MUST    If payout fails after debit, funds are reversed or held in a
               consistent state - no lost funds.
FR-40  MUST    Withdrawal requests are idempotent (idempotency key).
FR-41  MUST    Withdrawal requires sufficient funds; insufficient rejected.
FR-42  MUST    Withdrawal requires KYC status "verified".
FR-43  SHOULD  Payout failures are retried before final "failed" state.

7.7 TRANSACTION HISTORY
FR-44  MUST    Users can view paginated transaction history with accurate status.
FR-45  MUST    History is consistent with the ledger
               (no phantom or missing entries).
FR-46  MUST    Pagination is cursor-based (not OFFSET) to remain correct at scale.
FR-47  SHOULD  History supports filtering by type and status.

7.8 PAYMENT PROVIDER INTEGRATION
FR-48  MUST    System initiates payments (funding, payout) via provider API.
FR-49  MUST    System receives provider webhooks and verifies signatures.
FR-50  MUST    Provider call failures retried with exponential backoff;
               poison messages go to a dead-letter queue.
FR-51  MUST    Provider settlement reports can be ingested for reconciliation.
FR-52  SHOULD  Provider reference IDs stored and used for idempotency and
               reconciliation.

7.9 ADMIN TRANSACTION MANAGEMENT (Nuxt dashboard)
FR-53  MUST    Admins can list and inspect transactions and ledger entries
               (filterable by user, status, date) via Nuxt dashboard.
FR-54  MUST    Admins can retry failed jobs or transactions via Nuxt dashboard.
FR-55  MUST    Admins can reverse a transaction with a recorded reason
               via Nuxt dashboard; reversal creates compensating ledger entries
               (never edits or deletes).
FR-56  MUST    Every admin action is audit-logged
               (actor, action, target, before/after state, timestamp).
FR-57  MUST    Admin routes are authorised to admin role only (403 otherwise);
               Nuxt dashboard enforces role-based access.
FR-58  SHOULD  Admin can trigger a reconciliation run and view its report
               via Nuxt dashboard.

7.10 NOTIFICATIONS
FR-59  MUST    Users are notified on funding success, transfer received,
               withdrawal status change, and KYC status change.
FR-60  MUST    Notifications sent asynchronously via queue;
               never block money transactions.
FR-61  MUST    Notifications retried on failure and not duplicated
               (idempotent per event).
FR-62  SHOULD  Email first; push notifications (FCM) later.

7.11 FINANCIAL RECONCILIATION
FR-63  MUST    Scheduled job compares internal ledger against provider
               settlement reports.
FR-64  MUST    Discrepancies detected: missing credit, duplicate credit,
               amount mismatch, unmatched provider reference.
FR-65  MUST    Reconciliation runs idempotent and recorded
               (run ID, time, counts, discrepancies).
FR-66  MUST    Discrepancies stored and viewable by admin via Nuxt dashboard.
FR-67  SHOULD  Reconciliation can be triggered manually by admin
               in addition to schedule.

7.12 AUDIT LOGGING
FR-68  MUST    Sensitive actions recorded immutably: KYC transitions,
               transfers, funding, withdrawals, admin reversals, status changes,
               admin retries.
FR-69  MUST    Audit entries include actor, timestamp, action, target, and
               relevant before/after state.
FR-70  MUST    Audit entries correlatable to originating request
               (correlation/request ID).
FR-71  MUST    Audit log is append-only (no update/delete via application).
FR-72  SHOULD  Audit entries queryable by admin via Nuxt dashboard.

7.13 API RATE LIMITING
FR-73  MUST    Money endpoints (transfer, funding, withdrawal) and auth
               endpoints rate-limited.
FR-74  MUST    Rate limits are Redis-backed, per-user and/or per-IP.
FR-75  MUST    Exceeding limits returns HTTP 429 with clear message and
               retry-after.
FR-76  SHOULD  Different limits per endpoint class
               (auth stricter than read endpoints).


8. NON-FUNCTIONAL REQUIREMENTS
--------------------------------------------------------------------------------
NFR-01  Correctness
        No double spend under concurrent requests; ledger always balances.
        Verification: automated concurrency + invariant tests.

NFR-02  Idempotency
        Every money-moving operation safe to retry.
        Verification: replay tests per operation.

NFR-03  Atomicity
        Multi-step money movements succeed or fail as a unit.
        Verification: rollback tests.

NFR-04  Concurrency safety
        Simultaneous transfers cannot overdraw a wallet.
        Verification: locking strategy + load/concurrency test.

NFR-05  Recoverability
        Every failure state has a documented recovery path.
        Verification: transaction lifecycle doc.

NFR-06  Auditability
        Sensitive actions immutably traceable.
        Verification: audit log inspection.

NFR-07  Security
        Secrets managed securely; webhooks verified; private document storage;
        auth enforced. Verification: security review + tests.

NFR-08  Observability
        Key operations emit logs/metrics sufficient to diagnose failures.
        Verification: log/metric review.

NFR-09  Performance
        Money endpoints and history remain responsive at realistic load.
        Verification: load test.

NFR-10  Testability
        Core correctness properties covered by automated unit + integration tests.
        Verification: test suite.

NFR-11  Operability
        Admin can inspect, retry, reverse, reconcile without direct DB access
        (via Nuxt dashboard). Verification: admin demo.

NFR-12  Documentation
        Transaction lifecycle and failure recovery documented per state.
        Verification: docs.


9. KEY ENGINEERING CONSTRAINTS (BUSINESS-MANDATED)
--------------------------------------------------------------------------------
These are business requirements, not optional technical choices:

1.  Double-entry ledger
    Balance derived from ledger; invariant enforced and tested;
    entries immutable.

2.  Idempotency
    Idempotency keys on transfers, funding, withdrawals;
    webhook replay-safe.

3.  Database transactions
    Atomic money movements.

4.  Concurrent transfer safety
    Row locking or optimistic concurrency, demonstrated and tested.

5.  Retry mechanisms
    Exponential backoff + dead-letter queue for provider calls, jobs,
    notifications.

6.  Financial reconciliation
    Scheduled comparison against provider reports with discrepancy reporting.

7.  Audit logging
    Immutable, correlated, queryable.

8.  API rate limiting
    Redis-backed, per-user/IP, 429 on excess.


10. DATA REQUIREMENTS
--------------------------------------------------------------------------------
10.1 CORE ENTITIES (CONCEPTUAL)

User
  id, email/phone, password_hash, kyc_status, created_at

KYC Submission
  id, user_id, document refs, status, reviewed_by, reviewed_at, reason

Wallet
  id, user_id, currency, created_at

Ledger Entry
  id, transaction_id, wallet_id, direction (debit/credit), amount, created_at

Transaction
  id, type (funding/transfer/withdrawal/reversal), status, amount, reference,
  idempotency_key, created_at, updated_at

Payment Provider Event
  id, provider, event_id, payload, processed_at

Audit Log
  id, actor, action, target_type, target_id, before, after, correlation_id,
  created_at

Reconciliation Run
  id, started_at, finished_at, counts, discrepancy_summary

Notification
  id, user_id, type, payload, status, attempts

10.2 DATA RULES
- Ledger entries are append-only; no updates or deletes.
- Balances are derived; any cache must be rebuildable and reconciled.
- Idempotency keys are unique per operation scope.
- Provider event IDs are unique; replays are detected.
- Audit log is append-only.
- Money amounts stored as integers (minor units) or exact decimals -
  never floating point.


11. STATE MACHINES (MANDATORY)
--------------------------------------------------------------------------------
11.1 FUNDING
     initiated -> pending -> success | failed | expired

     State       Trigger                      Next       Failure handling
     initiated   User requests funding        pending    Provider call fails -> failed
     pending     Provider callback success    success    Credit wallet once
     pending     Provider callback failure    failed     No credit
     pending     No callback within TTL       expired    No credit

11.2 TRANSFER
     initiated -> completed | failed

     State       Trigger                      Next       Failure handling
     initiated   Atomic debit+credit succeeds completed  -
     initiated   Insufficient funds / DB err  failed     Rollback all; no partial state

11.3 WITHDRAWAL
     pending -> success | failed | reversed

     State       Trigger                      Next       Failure handling
     pending     Wallet debited, payout init  success    -
     pending     Payout fails                 failed -> reversed   Reverse debit or hold consistently
     pending     Payout ambiguous             pending    Retry with backoff

11.4 KYC
     unverified -> pending -> verified | rejected

     State       Trigger            Next
     unverified  User submits docs  pending
     pending     Approve (Nuxt)     verified
     pending     Reject (Nuxt)      rejected
     rejected    Resubmit           pending


12. ACCEPTANCE CRITERIA (BUSINESS SIGN-OFF)
--------------------------------------------------------------------------------
AC-01  Double spending prevented under concurrent requests on ZelqoPay.
       Evidence: automated concurrency test + documented locking strategy.

AC-02  Transaction consistency demonstrated.
       Evidence: automated tests proving ledger invariant + atomicity + rollback.

AC-03  Duplicate provider callbacks handled safely.
       Evidence: test replaying webhook N times -> credited exactly once.

AC-04  Transaction lifecycle and failure recovery documented.
       Evidence: state machine doc + per-state recovery procedure.

AC-05  Database locking and concurrency handling demonstrated.
       Evidence: code + test + explanation.

AC-06  Reconciliation detects a deliberate mismatch.
       Evidence: reconciliation run output + discrepancy report.

AC-07  Audit log captures admin reversal with reason + before/after state.
       Evidence: audit log sample + admin query in Nuxt dashboard.

AC-08  Rate limiter returns 429 under burst.
       Evidence: test/load evidence.

AC-09  Nuxt admin dashboard lists transactions and supports retry/reverse.
       Evidence: live demo.

AC-10  ZelqoPay deployed and demonstrable (not source-only).
       Evidence: live URL + demo video.

AC-11  Portfolio quality checklist satisfied.
       Evidence: README, architecture diagram, ER diagram, trade-off doc,
       Dockerfile/Compose, tests, CI/CD, security config, monitoring,
       cost estimate, demo video.


13. TEST REQUIREMENTS (MINIMUM)
--------------------------------------------------------------------------------
Unit - ledger
  Debit/credit balance per transaction; global invariant.

Unit - idempotency
  Same key returns same result; no duplicate effect.

Integration - transfer concurrency
  N simultaneous transfers from one wallet; only valid ones succeed.

Integration - webhook replay
  Same webhook N times -> one credit.

Integration - rollback
  Failure mid-transfer leaves no partial state.

Integration - withdrawal failure
  Payout failure after debit -> funds reversed or held correctly.

Integration - rate limit
  Burst -> 429.

Integration - reconciliation
  Deliberate mismatch detected.

Security - auth/authz
  Unauthenticated 401; non-admin 403; invalid webhook signature rejected;
  Nuxt dashboard role-based access enforced.

Audit
  Admin reversal (via Nuxt dashboard) produces audit entry with before/after.


14. ASSUMPTIONS & DEPENDENCIES
--------------------------------------------------------------------------------
ASSUMPTIONS
- Payment provider sandbox (e.g., Paystack, Flutterwave, Stripe) available.
- Baseline auth, DB, API skills exist; focus is financial correctness.
- Single currency sufficient.
- Laravel Go beta is acceptable for this project; breaking changes may occur
  between releases .
- Nuxt dashboard is a separate frontend application consuming backend APIs.

DEPENDENCIES
- Payment provider API + webhook capability.
- Queue backend: Laravel queues (database/Redis driver) OR Amazon SQS OR
  RabbitMQ .
- PostgreSQL as source of truth.
- Private object storage (S3) for KYC documents.
- Redis for rate limiting, locks, cache.
- Go 1.27 or later for Laravel Go .
- Nuxt 3+ for the administration dashboard.


15. RISKS
--------------------------------------------------------------------------------
Concurrency bug -> double spend
  Impact: Critical
  Mitigation: row locking + concurrency tests + documented strategy.

Duplicate webhook -> double credit
  Impact: Critical
  Mitigation: idempotency by provider event ID + replay tests.

Unbalanced ledger
  Impact: Critical
  Mitigation: invariant tests + derived balances + immutable entries.

Failed payout after debit -> lost funds
  Impact: High
  Mitigation: pending state + reversal/compensation + recovery doc.

Scope creep (KYC, notifications) delays ledger
  Impact: Medium
  Mitigation: phased delivery - core ledger/transfers first, hardening second.

Reconciliation treated as optional
  Impact: Medium
  Mitigation: mandatory acceptance criterion AC-06.

Float money arithmetic
  Impact: High
  Mitigation: integer minor units or exact decimals; enforced in review.

Laravel Go beta instability
  Impact: Medium
  Mitigation: pin version, monitor changelog, isolate framework-specific code
  so migration to stable release or alternative is contained.

Nuxt dashboard exposes admin actions to wrong roles
  Impact: High
  Mitigation: enforce authorization server-side; UI role checks are convenience
  only; automated security tests for 403.


16. DELIVERY PHASES (BUILD ORDER)
--------------------------------------------------------------------------------
PHASE 1A - CORE CORRECTNESS (build first)
- Auth (FR-01 to FR-05)
- Wallet + double-entry ledger (FR-14 to FR-18)
- Transfers with atomic DB transaction + idempotency (FR-28 to FR-36)
- Transaction history (FR-44 to FR-46)
- Basic admin list/inspect via Nuxt dashboard (FR-53)

PHASE 1B - HARDENING
- Concurrency tests + locking proof (FR-31, AC-01, AC-05)
- Funding + provider webhooks + idempotency (FR-20 to FR-27)
- Withdrawals + reversal logic (FR-37 to FR-43)
- Reconciliation (FR-63 to FR-67)
- Notifications via queue (FR-59 to FR-62)
- Audit logging (FR-68 to FR-72)
- Rate limiting (FR-73 to FR-76)
- KYC workflow + Nuxt review UI (FR-07 to FR-13)

PHASE 1C - PORTFOLIO COMPLETION
- Nuxt dashboard: retry/reverse/reconcile UI (FR-54 to FR-58)
- Monitoring/observability (NFR-08)
- Deployment, CI/CD, cost estimate, demo video (AC-10, AC-11)


17. DEFINITION OF DONE
--------------------------------------------------------------------------------
ZelqoPay is Done when:

1. All MUST functional requirements (FR-01 to FR-76) are implemented.
2. All engineering constraints (Section 9) hold and are proven by tests
   or documentation.
3. All acceptance criteria (AC-01 to AC-11) are satisfied with evidence.
4. All state machines (Section 11) are documented with failure/recovery
   procedures.
5. The system is deployed, operable, documented, and defensible against the
   six-question architectural challenge:
   - What did you choose?
   - Why?
   - What alternatives did you reject?
   - What were the trade-offs?
   - What happens when something fails?
   - What would you change at 10x scale?


================================================================================
IN ONE SENTENCE:
ZelqoPay is a digital wallet that moves money correctly under concurrency -
double-entry ledger, idempotent operations, atomic transactions, safe provider
integration, reconciliation, auditability, rate limiting - proven by tests,
documentation, and a live deployment, with a Nuxt administration dashboard.
================================================================================