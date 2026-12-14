#!/usr/bin/env bash
# Generates realistic traffic against the API Shield demo API so Cloudflare
# API Discovery sees >= 500 requests per endpoint over a continuous 10-day
# window. Runs from GitHub Actions (NOT a Cloudflare Worker), since Discovery
# explicitly excludes traffic originating from Cloudflare Workers.
set -uo pipefail

BASE_URL="${BASE_URL:-https://api.liberation.solonenterprise.uk}"

USER_IDS=(1 2 3 4 5)
PRODUCT_IDS=(1 2 3 4)

rand_pick() {
  local arr=("$@")
  echo "${arr[$((RANDOM % ${#arr[@]}))]}"
}

call() {
  local method="$1" path="$2" data="${3:-}"
  local code
  if [[ -n "$data" ]]; then
    code=$(curl -s -o /dev/null -w "%{http_code}" -X "$method" \
      -H "content-type: application/json" -d "$data" \
      "$BASE_URL$path")
  else
    code=$(curl -s -o /dev/null -w "%{http_code}" -X "$method" "$BASE_URL$path")
  fi
  echo "$method $path -> $code"
}

uid=$(rand_pick "${USER_IDS[@]}")
pid=$(rand_pick "${PRODUCT_IDS[@]}")
qty=$(( (RANDOM % 3) + 1 ))

call GET "/api/health"
call GET "/api/users"
call GET "/api/users/$uid"
call GET "/api/products"
call GET "/api/products/$pid"
call POST "/api/orders" "{\"userId\":$uid,\"productId\":$pid,\"quantity\":$qty}"
call GET "/api/orders/1001"
