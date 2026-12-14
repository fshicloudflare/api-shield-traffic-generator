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

## Why a self-looping job instead of a `schedule` trigger?

GitHub's `schedule` trigger is explicitly best-effort and was observed in
practice to not fire at all for 2.5+ hours on a fresh `*/10 * * * *` cron.
That's not reliable enough for a strict "500 requests per endpoint over a
continuous 10-day period" requirement.

Instead, `.github/workflows/generate-traffic.yml` runs a single job that:

1. Loops internally for ~5.5 hours, calling every endpoint of the demo API
   every 10 minutes using plain `sleep 600` (precise, not dependent on
   GitHub's cron scheduler).
2. Just before hitting the 6-hour GitHub-hosted runner limit, re-triggers a
   fresh run of itself via the GitHub API (`gh workflow run`), using a
   repo-scoped PAT stored as the `RERUN_TOKEN` secret — the default
   `GITHUB_TOKEN` is blocked from re-triggering workflow runs by design, to
   prevent infinite loops.
3. Stops re-arming automatically once `STOP_AFTER_EPOCH` (10 days + buffer)
   is reached.

A low-frequency `schedule: "*/30 * * * *"` trigger acts as a watchdog: if
the self-rearm chain ever dies (e.g. a run fails before the re-arm step),
the next watchdog tick detects no active chain and starts a new one. It
no-ops if a chain is already running, so it won't create duplicate chains.

Each iteration calls `scripts/generate-traffic.sh`, which hits every
endpoint of the demo API with varying path parameters and a JSON body for
the `POST /api/orders` call. All requests expect `2xx` responses (required
for Discovery to count them).

## Requirements being satisfied

Cloudflare Discovery requires, for each endpoint:

- A `2xx` response from the Cloudflare edge.
- Traffic not originating directly from a Cloudflare Worker.
- **At least 500 requests within a continuous 10-day period.**

At ~7 requests every 10 minutes (~1,000/day), each endpoint should
individually clear 500 requests well within 10 days, with significant
margin.

## Setup (already done)

A fine-grained PAT scoped only to this repo, with **Actions: Read and
write** permission, is stored as the `RERUN_TOKEN` secret. Without it the
chain cannot re-arm itself and will stop after one ~5.5h run.

## Manually triggering/restarting the chain

Use the **Run workflow** button under the Actions tab, or:

```bash
gh workflow run generate-traffic.yml
```

## Monitoring

```bash
gh run list --workflow generate-traffic.yml --limit 10
```

## Stopping early

Disable the workflow (`gh workflow disable generate-traffic.yml`) or delete
this repo once you've confirmed the demo in the Cloudflare dashboard under
**Security → Web Assets → Operations → Discovered**.
