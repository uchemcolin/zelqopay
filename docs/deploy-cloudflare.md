# Cloudflare Nuxt hosting plan

This plan hosts the Nuxt wallet and admin on Cloudflare. The Laravel Go API, worker, scheduler, Postgres, Redis, and S3 stay on AWS. See [deploy-aws.md](deploy-aws.md).

This is a plan, not a live deploy.

## Why Cloudflare for Nuxt

Nuxt is a Node SSR app. Cloudflare Pages or Workers can serve it close to users, with TLS and a simple custom domain. The API remains on AWS because the ledger, queues, and KYC files are already planned there.

## Topology

```mermaid
flowchart LR
  Browser[Browser] --> CF[Cloudflare Pages or Workers]
  Flutter[Flutter] --> API[AWS ALB and ECS API]
  CF -->|NUXT_PUBLIC_API_BASE| API
  Paystack[Paystack] --> API
```

Flutter never talks to Cloudflare. It calls the AWS API host directly.

## What Cloudflare hosts

- Nuxt production build
- Static assets
- SSR for wallet and `/admin`
- Custom domain, for example `app.zelqopay.example`

Cloudflare does not host:

- Laravel Go API
- queue worker
- scheduler
- Postgres
- Redis
- KYC files
- Paystack webhooks

## Environment

On the Cloudflare project:

- `NUXT_PUBLIC_API_BASE=https://api.zelqopay.example/api`

On the AWS API:

- `CORS_ALLOWED_ORIGINS=https://app.zelqopay.example`
- If a preview domain is used, add that origin too
- `APP_URL` stays the API URL

The Nuxt auth cookie lives on the Cloudflare origin. API calls still send `Authorization: Bearer`.

## CORS

Browser calls from Cloudflare to AWS are cross-origin. The API must allow the Cloudflare origin. Native Flutter is unaffected because it sends no `Origin`.

Preflight `OPTIONS /api/*` must return the Cloudflare origin in `Access-Control-Allow-Origin`.

## Deploy steps

1. Deploy the AWS API first and confirm `GET https://api.zelqopay.example/up`.
2. Build Nuxt with `NUXT_PUBLIC_API_BASE` set to the AWS API.
3. Create a Cloudflare Pages or Workers project from the `web` app.
4. Attach `app.zelqopay.example` and issue TLS.
5. Add the Cloudflare origin to `CORS_ALLOWED_ORIGINS` on ECS and redeploy the API.
6. Open login, register, wallet, and `/admin` against the live API.
7. Confirm a Paystack webhook still hits AWS, not Cloudflare.

## Autoscaling

Cloudflare Pages and Workers scale at the edge. There is no Nuxt replica count to manage.

The API, worker, and scheduler stay on AWS. Scale those with ECS Application Auto Scaling as described in [deploy-aws.md](deploy-aws.md). Keep the scheduler at one replica. A traffic spike on the Cloudflare UI still lands on the AWS API, so the API max task count and ALB request-count policy must cover that spike.

## Caching

- Do not cache authenticated API responses at Cloudflare
- Static Nuxt assets can be cached
- SSR HTML for logged-in wallet pages should stay uncached or vary by session

## Rollback

- Cloudflare keeps previous deployments; roll back the Pages/Workers release
- If CORS was changed for a new origin, restore the previous allowlist on the API

## When to keep Nuxt on AWS instead

Keep Nuxt on ECS if you want one cloud, one VPC story, and no cross-origin browser calls. Use Cloudflare when you want the web UI on a global edge while the ledger stays on AWS.
