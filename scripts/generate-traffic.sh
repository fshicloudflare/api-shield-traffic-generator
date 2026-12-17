#!/usr/bin/env bash
# Generates realistic traffic against the API Shield demo API so Cloudflare
# API Discovery sees >= 500 requests per endpoint over a continuous 10-day
# window. Runs from GitHub Actions (NOT a Cloudflare Worker), since Discovery
# explicitly excludes traffic originating from Cloudflare Workers.
set -uo pipefail

BASE_URL="${BASE_URL:-https://api.liberation.solonenterprise.uk}"
SESSION_HEADER_NAME="${SESSION_HEADER_NAME:-apichocolate}"

USER_IDS=(1 2 3 4 5)
PRODUCT_IDS=(1 2 3 4)

rand_pick() {
  local arr=("$@")
  echo "${arr[$((RANDOM % ${#arr[@]}))]}"
}

# Each simulated user keeps a stable session identifier across iterations so
# Cloudflare's Session Identifiers / BOLA detection / per-session rate
# limiting have a consistent value to key off of.
uid=$(rand_pick "${USER_IDS[@]}")
pid=$(rand_pick "${PRODUCT_IDS[@]}")
qty=$(( (RANDOM % 3) + 1 ))
session_id="demo-session-user-${uid}"

call() {
  local method="$1" path="$2" data="${3:-}"
  local code
  if [[ -n "$data" ]]; then
    code=$(curl -s -o /dev/null -w "%{http_code}" -X "$method" \
      -H "content-type: application/json" \
      -H "${SESSION_HEADER_NAME}: ${session_id}" \
      -d "$data" \
      "$BASE_URL$path")
  else
    code=$(curl -s -o /dev/null -w "%{http_code}" -X "$method" \
      -H "${SESSION_HEADER_NAME}: ${session_id}" \
      "$BASE_URL$path")
  fi
  echo "$method $path (session=$session_id) -> $code"
}

call GET "/api/health"
call GET "/api/users"
call GET "/api/users/$uid"
call GET "/api/products"
call GET "/api/products/$pid"
call POST "/api/orders" "{\"userId\":$uid,\"productId\":$pid,\"quantity\":$qty}"
call GET "/api/orders/1001"

# Occasionally simulate a single session hammering one endpoint, so that once
# a Rate Limiting rule keyed on the SESSION_HEADER_NAME is configured in the
# dashboard, there is real traffic to trigger and demonstrate it against.
if (( RANDOM % 5 == 0 )); then
  echo "--- burst: session $session_id hitting /api/products rapidly ---"
  for _ in $(seq 1 20); do
    call GET "/api/products"
  done
fi
