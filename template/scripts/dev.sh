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
( cd web && bunx vite ) &
vite_pid=$!
trap 'kill $vite_pid 2>/dev/null; exit' EXIT INT TERM
bunx wrangler dev
