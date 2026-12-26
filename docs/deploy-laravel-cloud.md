# Laravel Cloud deploy plan

This is an alternative host for the Laravel Go API. Nuxt can stay on AWS, Cloudflare, or another Node host. This is a plan, not a live deploy.

## Fit

Laravel Cloud is the shortest path if the team wants a managed Laravel-style runtime, attached Postgres, and less VPC work than ECS. ZelqoPay is Laravel Go, so confirm the platform can run the Go binary, a queue worker, and a scheduler before choosing this path over AWS.

## Topology

```mermaid
flowchart LR
  Clients[Nuxt and Flutter] --> Cloud[Laravel Cloud API]
  Cloud --> PG[(Managed Postgres)]
  Cloud --> Redis[(Managed Redis)]
  Cloud --> S3[(S3 or compatible storage)]
  Worker[Queue worker] --> PG
  Worker --> Redis
  Scheduler[Scheduler] --> Redis
```

## Services to run

- API process serving the Laravel Go binary
- Worker: `queue:work`
- Scheduler: `schedule:work`
- Managed Postgres with SSL
- Redis for queue, cache, and rate limits
- Object storage for KYC, `FILESYSTEM_DISK=s3` or the platform equivalent

## Environment

Same production contract as AWS:

- `APP_ENV=production`
- `APP_DEBUG=false`
- `APP_KEY`, `APP_URL`
- `DATABASE_URL` with SSL
- `REDIS_URL`
- `QUEUE_CONNECTION=redis`
- `CACHE_STORE=redis`
- `FILESYSTEM_DISK=s3`
- mail, Paystack, and `CORS_ALLOWED_ORIGINS`

## Deploy steps

1. Confirm Laravel Cloud can run a custom Go process, a worker, and a scheduler.
2. Create the app, Postgres, and Redis.
3. Set secrets and storage.
4. Deploy the API image or build.
5. Run `migrate --force`.
6. Start worker and scheduler.
7. Point the Nuxt `NUXT_PUBLIC_API_BASE` and Paystack webhook at the Cloud API URL.
8. Allow the Nuxt origin in `CORS_ALLOWED_ORIGINS`.

## Autoscaling

If Laravel Cloud can scale the API process, set a minimum of two API instances and scale on CPU or request rate. Scale the worker on CPU or queue depth, starting at one worker.

Keep exactly one scheduler. Do not let the platform start a second `schedule:work` process.

If the platform cannot autoscale a custom Go binary, stay on a fixed size and move to AWS when load needs automatic capacity.

## Trade-offs versus AWS

- Less infrastructure to design
- Less control over VPC, ALB, and task sizing
- Still need a separate Nuxt host
- Platform support for Laravel Go must be verified; AWS ECS is the safer default for a Go binary

## Rollback

Keep the previous release on the platform and avoid irreversible migrations without a restore plan.
