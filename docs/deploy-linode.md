# Linode deploy plan

This is an alternative full-stack host. It is a plan, not a live deploy.

## Fit

Linode, now Akamai Connected Cloud, is a reasonable VPS or Kubernetes host if the team wants lower cost and is willing to operate more of the stack than AWS Fargate.

## Topology

```mermaid
flowchart TB
  Users[Nuxt and Flutter] --> LB[NodeBalancer plus TLS]
  LB --> API[API container or VM]
  LB --> Nuxt[Nuxt container or VM]
  API --> PG[(Managed Postgres)]
  API --> Redis[(Redis)]
  API --> Obj[(Object Storage)]
  Worker[Worker] --> PG
  Scheduler[Scheduler] --> Redis
```

## Recommended products

| Need | Linode product |
| --- | --- |
| API, worker, scheduler, Nuxt | Kubernetes or Docker on Compute instances |
| Ingress | NodeBalancer with TLS |
| Database | Managed Postgres |
| Queue and cache | Managed Redis, or Redis on a private instance |
| KYC files | Object Storage, S3-compatible |
| Images | Private registry or GHCR |

A single VM can run Compose for a small first deploy. Production should still separate API, worker, and scheduler, and should not put Postgres on the same disk as the app without backups.

## Environment

- `DATABASE_URL` to Managed Postgres with SSL
- `REDIS_URL` to private Redis
- `FILESYSTEM_DISK=s3` with Linode Object Storage endpoint and keys
- `CORS_ALLOWED_ORIGINS` set to the Nuxt hostname
- Paystack webhook on the public API hostname

## Deploy steps

1. Create a VPC or private VLAN, Managed Postgres, Redis, and Object Storage.
2. Build and push the API and Nuxt images.
3. Run API, worker, scheduler, and Nuxt as separate services.
4. Put NodeBalancer in front of API and Nuxt, or use two hostnames.
5. Run migrations.
6. Point DNS, CORS, and Paystack at the public hosts.
7. Enable backups for Postgres and Object Storage.

## Autoscaling

On Linode Kubernetes:

- Horizontal Pod Autoscaler for API and Nuxt on CPU, minimum two API pods
- HPA for the worker on CPU, or a queue-depth custom metric if available
- Scheduler Deployment with `replicas: 1`
- NodeBalancer in front of the API and Nuxt Services
- Cluster autoscaler or extra node pools when pods cannot schedule

On the VM path, add Compute instances behind the NodeBalancer and keep one scheduler VM or process. Managed Postgres storage can grow; plan a replica before read traffic needs it.

## Trade-offs versus AWS

- Lower cost and simpler billing
- More operator work for patching, scaling, and failover
- Object Storage is S3-compatible, so the Laravel S3 disk can work with a custom endpoint
- No ECS/Fargate equivalent unless Kubernetes is used

## Rollback

Keep previous image tags and database backups. Roll the API, worker, and scheduler together so job code matches the API.
