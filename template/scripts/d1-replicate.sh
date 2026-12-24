#!/usr/bin/env bash
# `bun run d1:replicate`: Enable D1 read replication (mode=auto) on the remote database (idempotent)
set -e
cd "$(dirname "$0")/.."

command -v jq >/dev/null 2>&1 || { echo "✗ d1:replicate requires jq (https://jqlang.org)" >&2; exit 1; }

# wrangler.jsonc is JSONC (comments + trailing commas); jq only parses strict
# JSON. Strip whole-line // comments and trailing commas via node (pinned in
# package.json, unlike python3) before piping to jq. The ^\s*// anchor leaves //
# inside string values such as https:// URLs intact.
wrangler_json() {
  node -e 'const fs=require("fs"); const s=fs.readFileSync(process.argv[1],"utf8").replace(/^\s*\/\/.*$/gm,"").replace(/,(\s*[}\]])/g,"$1"); process.stdout.write(s);' wrangler.jsonc
}

placeholder="REPLACE_WITH_ID_FROM_wrangler_d1_create"
db_id=$(wrangler_json | jq -r '.d1_databases[0].database_id')
if [ "$db_id" = "$placeholder" ] || [ -z "$db_id" ] || [ "$db_id" = "null" ]; then
  echo "✗ wrangler.jsonc has no database_id yet — run: bun run d1:create" >&2
  exit 1
fi

if [ -n "${CLOUDFLARE_API_TOKEN:-}" ]; then
  cfcurl() { curl -sS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "$@"; }
elif [ -n "${CLOUDFLARE_API_KEY:-}" ] && [ -n "${CLOUDFLARE_EMAIL:-}" ]; then
  cfcurl() { curl -sS -H "X-Auth-Email: $CLOUDFLARE_EMAIL" -H "X-Auth-Key: $CLOUDFLARE_API_KEY" "$@"; }
else
  echo "✗ d1:replicate needs one of:" >&2
  echo "    CLOUDFLARE_API_TOKEN           (scoped, needs D1: Edit)" >&2
  echo "    CLOUDFLARE_API_KEY + CLOUDFLARE_EMAIL  (global key fallback)" >&2
  exit 1
fi

API=https://api.cloudflare.com/client/v4
acct="${CLOUDFLARE_ACCOUNT_ID:-}"
if [ -z "$acct" ]; then
  acct=$(cfcurl "$API/accounts" | jq -r '.result[0].id // empty')
fi
[ -n "$acct" ] || { echo "✗ could not determine CF account id (set CLOUDFLARE_ACCOUNT_ID)" >&2; exit 1; }

current=$(cfcurl "$API/accounts/$acct/d1/database/$db_id" | jq -r '.result.read_replication.mode // "disabled"')
if [ "$current" = "auto" ]; then
  echo "✓ D1 read replication already enabled (mode=auto) — skipping"
  exit 0
fi

resp=$(cfcurl -X PUT -H "Content-Type: application/json" "$API/accounts/$acct/d1/database/$db_id" -d '{"read_replication":{"mode":"auto"}}')
if printf '%s' "$resp" | jq -e '.success' >/dev/null; then
  echo "✓ D1 read replication enabled (mode=auto)"
else
  echo "✗ failed to enable read replication: $resp" >&2
  exit 1
fi
