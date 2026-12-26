# DigitalOcean deploy plan

This is an alternative full-stack host. It is a plan, not a live deploy.

## Fit

DigitalOcean App Platform or Droplets can run the dockerized API and Nuxt with Managed Postgres, Managed Redis, and Spaces. It is simpler than raw AWS and less Laravel-specific than Laravel Cloud.

## Topology

```mermaid
flowchart TB
  Users[Nuxt and Flutter] --> App[App Platform or load balancer]
  App --> API[API service]
  App --> Nuxt[Nuxt service]
  API --> PG[(Managed Postgres)]
  API --> Redis[(Managed Redis)]
  API --> Spaces[(Spaces)]
  Worker[Worker component] --> PG
  Scheduler[Scheduler component] --> Redis
```

## Recommended products

| Need | DigitalOcean product |
| --- | --- |
| API, worker, scheduler, Nuxt | App Platform components, or Droplets plus a load balancer |
| Database | Managed Postgres |
| Queue and cache | Managed Redis |
| KYC files | Spaces, S3-compatible |
| TLS | App Platform or load balancer certificates |

App Platform is the closer match to ECS: separate API, worker, and scheduler components from the same image.

## Environment

- `DATABASE_URL` to Managed Postgres with SSL
- `REDIS_URL` to Managed Redis
- `FILESYSTEM_DISK=s3` with Spaces endpoint, region, and keys
- `CORS_ALLOWED_ORIGINS` set to the Nuxt hostname
- Paystack webhook on the public API hostname

## Deploy steps

1. Create Managed Postgres, Managed Redis, and a private Spaces bucket.
2. Create an App Platform app from the API image with three components: web API, worker, scheduler.
3. Create a second app or component for Nuxt, with `NUXT_PUBLIC_API_BASE` pointing at the API.
4. Run migrations as a job or one-off console command.
5. Attach domains and TLS.
6. Set CORS and the Paystack webhook.
7. Enable database backups and Spaces versioning if available.

## Autoscaling

On App Platform:

- Enable autoscaling for the API web component on CPU, minimum two instances
- Enable autoscaling for the Nuxt component the same way
- Scale the worker component by instance count when queue lag grows
- Keep the scheduler component at instance count 1

On Droplets, put API and Nuxt behind a load balancer, add droplets as load grows, and keep one scheduler. Managed Postgres can add storage; add a read replica when history and admin lists dominate.

## Trade-offs versus AWS

- Faster to stand up than ECS, RDS, and ElastiCache
- Smaller ceiling for custom networking and multi-account controls
- Spaces works with the S3 disk through a custom endpoint
- App Platform worker and scheduler support must be confirmed for the Laravel Go commands

## Rollback

App Platform keeps previous deployments. Roll back API, worker, and scheduler together. Restore Postgres from backup only if a migration cannot be reversed.
