#!/usr/bin/env bash
# `bun run dev`
set -e
cd "$(dirname "$0")/.."

# Vite serves the SPA with hot-module reload on :5173; wrangler dev runs
# the Worker on :8787. Vite's `server.proxy` forwards `/api` (extend in
# web/vite.config.ts as the worker grows new top-level routes) so the
# React app sees a single origin. Browse to http://localhost:5173 —
# BETTER_AUTH_URL in .dev.vars must match it (the `init` task seeds
# that automatically). The trap kills the background vite when wrangler
# exits (Ctrl+C, crash).
#
# Both vite and wrangler dev stay on localhost — nothing is bound to a
# network interface.
#
# The AI binding is `remote: true`, so plain `wrangler dev` needs a Cloudflare
# login. Without one, run everything locally. (`whoami` alone exits 0 when
# logged out; `--json` exits non-zero.)
dev_flags=""
if ! bunx wrangler whoami --json >/dev/null 2>&1; then
  echo "ℹ Not logged in to Cloudflare — running local only, so /api/chat (Workers AI) will fail." >&2
  echo "  For chat, run \`bunx wrangler login\` (or export CLOUDFLARE_API_TOKEN) and restart." >&2
  dev_flags="--local"
fi
( cd web && bunx vite ) &
vite_pid=$!
trap 'kill $vite_pid 2>/dev/null; exit' EXIT INT TERM
bunx wrangler dev $dev_flags
