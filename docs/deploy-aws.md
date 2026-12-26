# AWS deploy plan

This is the chosen production path. It is a plan, not a live deploy.

## Why AWS

ZelqoPay already expects managed Postgres, S3 KYC storage, and a dockerized Laravel Go API. AWS maps those decisions to RDS, S3, and ECS Fargate. An Application Load Balancer is required so TLS, health checks, and more than one API task can sit behind one hostname.

## Target topology

```mermaid
flowchart TB
  Users[Nuxt and Flutter] --> ALB[ALB plus ACM]
  ALB --> API[ECS Fargate API]
  API --> RDS[(RDS Postgres)]
  API --> Redis[(ElastiCache Redis)]
  API --> S3[(S3 KYC bucket)]
  Worker[ECS Fargate worker] --> RDS
  Worker --> Redis
  Worker --> S3
  Scheduler[ECS Fargate scheduler] --> Redis
  NuxtAWS[ECS Fargate Nuxt] --> ALB
  Paystack[Paystack] -->|webhook| ALB
```

Nuxt may also run on Cloudflare. See [deploy-cloudflare.md](deploy-cloudflare.md).

## Services

| Service | AWS product | Notes |
| --- | --- | --- |
| API | ECS Fargate | Laravel Go image, port 8000, health `/up` |
| Worker | ECS Fargate | Same image, command `queue:work` |
| Scheduler | ECS Fargate | Same image, command `schedule:work` |
| Nuxt | ECS Fargate, optional | Node image, `NUXT_PUBLIC_API_BASE` points at the API host |
| Ingress | ALB + ACM | Required. Terminate TLS, route `/api` and `/up` to API |
| Database | RDS Postgres | Private subnets, SSL, not publicly reachable from the internet |
| Cache and queue | ElastiCache Redis | Private, same VPC as ECS |
| Files | S3 | Private bucket, `FILESYSTEM_DISK=s3` |
| Images | ECR | API image and Nuxt image |
| Secrets | Secrets Manager or SSM | `APP_KEY`, DB password, Redis, Paystack, Resend, AWS keys |
| Logs | CloudWatch | Optional, recommended. Container logs and ALB access logs |

## Network

- One VPC, public subnets for the ALB, private subnets for ECS, RDS, and ElastiCache
- NAT gateway so Fargate can pull images and call Paystack or Resend
- Security groups: ALB to API only; API/worker/scheduler to RDS 5432 and Redis 6379; S3 through IAM, not a public bucket

## Load balancer

Yes, an ALB is required.

- One public hostname, for example `api.zelqopay.example`
- HTTPS with an ACM certificate
- Target group health check on `/up`
- At least two API tasks in production so a task replacement does not drop the API
- Worker and scheduler are not attached to the ALB

A second ALB listener or a separate Nuxt service can serve `app.zelqopay.example` if Nuxt stays on AWS. CloudFront is optional in front of that Nuxt service for edge caching of static assets.

## Environment

Set these on API, worker, and scheduler:

- `APP_ENV=production`
- `APP_DEBUG=false`
- `APP_KEY`
- `APP_URL=https://api.zelqopay.example`
- `DATABASE_URL=postgres://USER:PASSWORD@RDS_HOST:5432/zelqopay?sslmode=require`
- `REDIS_URL=redis://ELASTICACHE_HOST:6379`
- `QUEUE_CONNECTION=redis`
- `CACHE_STORE=redis`
- `FILESYSTEM_DISK=s3`
- `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION`, `AWS_BUCKET`
- `MAIL_MAILER=resend`, `RESEND_API_KEY`, `MAIL_FROM_ADDRESS`
- `PAYSTACK_SECRET_KEY`, `PAYSTACK_PUBLIC_KEY`, `PAYSTACK_WEBHOOK_SECRET`
- `CORS_ALLOWED_ORIGINS=https://app.zelqopay.example`

If Nuxt is on Cloudflare, add that origin to `CORS_ALLOWED_ORIGINS`.

## Deploy steps

1. Create VPC, subnets, NAT, and security groups.
2. Create RDS Postgres and ElastiCache Redis.
3. Create a private S3 bucket and IAM policy for object read/write and signed URLs.
4. Create ECR repositories and push the API and Nuxt images.
5. Create the ECS cluster, task definitions, and services for API, worker, and scheduler.
6. Create the ALB, target group, ACM certificate, and DNS.
7. Run migrations once from a one-off ECS task: `migrate --force`.
8. Point Paystack webhooks at `https://api.zelqopay.example/api/webhooks/paystack`.
9. Enable ECS Application Auto Scaling for API, worker, and Nuxt. Leave the scheduler at desired count 1.
10. Optionally enable CloudWatch log groups, CPU/memory alarms, ALB 5xx alarms, and RDS storage alarms. CloudWatch metrics are the usual scale signals.

## Autoscaling

Use ECS Service Application Auto Scaling. Do not autoscale the scheduler.

| Service | Min | Max | Scale on | Notes |
| --- | --- | --- | --- | --- |
| API | 2 | 8 | CPU 60% and ALB `RequestCountPerTarget` | Keep at least two tasks behind the ALB |
| Nuxt on ECS | 2 | 6 | CPU 60% | Skip this if Nuxt is on Cloudflare |
| Worker | 1 | 6 | CPU 60% and Redis queue depth | Scale out when `queue:work` lags |
| Scheduler | 1 | 1 | none | One `schedule:work` process so expiry and reconciliation run once |

Also enable:

- RDS storage autoscaling, with a max allocated storage cap
- ElastiCache replica or node-size scale when memory or connections climb; Multi-AZ for failover
- Target tracking cooldowns so a webhook burst does not flap the API service

`DB_MAX_CONNECTIONS` times the API, worker, and scheduler task count must stay under RDS `max_connections`. Raise the RDS instance or lower per-task pools before raising the API max.

## CloudWatch

CloudWatch is optional. The API can run without it. Include it when you want:

- container logs
- ALB 5xx and latency
- RDS CPU, connections, and storage
- Redis memory
- alarms for failed health checks

## Rollback

- Keep the previous ECR image tags
- ECS can roll a service back to the last healthy task definition
- Database migrations must stay backward compatible for one release, or a restore plan must exist before a breaking migration

## Out of scope for this plan

- Live account provisioning
- Flutter store release
- Multi-region failover
