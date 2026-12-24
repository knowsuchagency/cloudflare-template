#!/usr/bin/env bash
# `bun run setup`: the pinned node and bun, the dependencies, a .dev.vars if there is
# none, the local D1 schema, the Worker types and the SPA bundle. It touches nothing
# remote. A claude.ai cloud session runs this as it starts (.claude/settings.json),
# before bun has the pinned version, so it needs nothing but bash.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/toolchain.sh

bun install
bun install --cwd web

if [ -f .dev.vars ]; then
  echo "• .dev.vars already exists — leaving it alone"
else
  {
    echo "BETTER_AUTH_URL=http://localhost:5173"
    printf 'BETTER_AUTH_SECRET=%s\n' "$(openssl rand -base64 32)"
  } > .dev.vars
  echo "✓ created .dev.vars"
fi

bun run db:migrate:local
bunx wrangler types
bun run web:build

# keep the pinned node and bun on PATH for the rest of the cloud session
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"$node_dir/bin:$bun_dir/bin:\$PATH\"" >>"$CLAUDE_ENV_FILE"
fi
