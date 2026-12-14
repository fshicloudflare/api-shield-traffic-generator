# API Shield Demo — Traffic Generator

Generates realistic, continuous traffic against a demo REST API
(`https://api.liberation.solonenterprise.uk`) so that Cloudflare
[API Shield Discovery](https://developers.cloudflare.com/api-shield/security/api-discovery/)
can identify its endpoints.

## Why GitHub Actions?

Cloudflare Discovery explicitly excludes traffic that originates directly
from a Cloudflare Worker (e.g. a Worker-based cron job calling another
Worker). This workflow runs on GitHub-hosted runners instead, so the
requests count as normal third-party traffic.

## How it works

- `.github/workflows/generate-traffic.yml` runs on a schedule (every ~10
  minutes) via the GitHub Actions `schedule` trigger.
- Each run executes `scripts/generate-traffic.sh`, which calls every
  endpoint of the demo API once, with varying path parameters and a JSON
  body for the `POST /api/orders` call.
- All requests expect `2xx` responses (required for Discovery to count
  them).

## Requirements being satisfied

Cloudflare Discovery requires, for each endpoint:

- A `2xx` response from the Cloudflare edge.
- Traffic not originating directly from a Cloudflare Worker.
- **At least 500 requests within a continuous 10-day period.**

At ~7 requests every 10 minutes (~1,000/day), each endpoint should
individually clear 500 requests well within 10 days, with margin for
GitHub Actions scheduling delays.

## Manually triggering a run

Use the **Run workflow** button under the Actions tab, or:

```bash
gh workflow run generate-traffic.yml
```

## Stopping

Disable or delete the workflow (or this repo) once you've confirmed the
demo in the Cloudflare dashboard under
**Security → Web Assets → Operations → Discovered**.
