#!/usr/bin/env bash
# `bun run update-from-template [--defaults]`
set -e
cd "$(dirname "$0")/.."

# in a function: the update can rewrite this file while bash is running it
main() {
command -v uvx >/dev/null 2>&1 || { echo "✗ update-from-template requires uvx (https://docs.astral.sh/uv/)" >&2; exit 1; }

if [ ! -f .copier-answers.yml ]; then
  echo "✗ .copier-answers.yml not found — this project was not generated from a copier template" >&2
  exit 1
fi

# Copier refuses to update a dirty tree (including untracked files) so conflicts
# can be reviewed via `git diff`. Match its check here for a faster, clearer error.
if [ -n "$(git status --porcelain)" ]; then
  echo "✗ working tree is dirty — commit, stash, or .gitignore changes before updating" >&2
  exit 1
fi

# --trust is needed because copier.yml defines _tasks (tool and dependency
# installs, wrangler types) which copier refuses to run untrusted. We're trusting our own
# template; a user who's worried can inspect copier.yml first.
extra=""
if [ "${1:-}" = "--defaults" ]; then
  extra="--defaults"
  shift
fi

uvx copier update --trust $extra "$@"

echo "✓ template update applied — review changes with \`git status\` / \`git diff\`."
echo "  Conflict markers (if any) are inline; resolve, then commit."
}
main "$@"
exit
