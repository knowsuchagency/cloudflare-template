#!/usr/bin/env bash
# `bun run stripe:bootstrap [--url <origin>]`
set -e
cd "$(dirname "$0")/.."

if [ -z "${STRIPE_SECRET_KEY:-}" ] && [ -f .dev.vars ]; then
  STRIPE_SECRET_KEY=$(grep -E '^STRIPE_SECRET_KEY=' .dev.vars | head -1 | cut -d= -f2-)
  export STRIPE_SECRET_KEY
fi
if [ -z "${STRIPE_SECRET_KEY:-}" ]; then
  echo "✗ STRIPE_SECRET_KEY not set — export it or add it to .dev.vars" >&2
  echo "  (grab a sandbox key at https://dashboard.stripe.com/test/apikeys)" >&2
  exit 1
fi
bun scripts/stripe-bootstrap.ts "$@"
