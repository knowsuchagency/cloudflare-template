# Sourced from the project root: puts the node and bun that package.json pins on PATH,
# installing them first if they are missing. Both come from the npm registry, which the
# isb sandbox and claude.ai cloud sessions can each reach.
toolchain="${TOOLCHAIN_DIR:-$HOME/.local/share/toolchain}"
node_version="$(sed -n 's/.*"node": *"\([0-9][^"]*\)".*/\1/p' package.json | head -1)"
bun_version="$(sed -n 's/.*"packageManager": *"bun@\([^"+]*\).*/\1/p' package.json | head -1)"
host_os="$(uname -s | tr '[:upper:]' '[:lower:]')" # linux or darwin
case "$(uname -m)" in aarch64 | arm64) npm_arch=arm64 bun_arch=aarch64 ;; *) npm_arch=x64 bun_arch=x64 ;; esac
node_pkg="node-$host_os-$npm_arch" # npm names the Apple Silicon one differently
[ "$node_pkg" != node-darwin-arm64 ] || node_pkg=node-bin-darwin-arm64

# fetch_tool <npm package> <tarball name> <version> <dir>: unpacked aside, then moved in
# place, so an interrupted download never looks installed
fetch_tool() {
  [ -d "$4" ] && return 0
  mkdir -p "$toolchain"
  local tmp
  tmp="$(mktemp -d "$toolchain/.tmp.XXXXXX")"
  if curl -fsSL "https://registry.npmjs.org/$1/-/$2-$3.tgz" | tar xz -C "$tmp" --strip-components=1; then
    mv "$tmp" "$4" 2>/dev/null || rm -rf "$tmp"
  else
    rm -rf "$tmp"
    echo "✗ could not install $1@$3" >&2
    return 1
  fi
}

node_dir="$toolchain/node-$node_version"
bun_dir="$toolchain/bun-$bun_version"
# node 26 links libatomic, which a bare Ubuntu lacks; only root (a cloud session) can add it
if [ "$host_os" = linux ] && ! ldconfig -p | grep -q 'libatomic\.so\.1' && [ "$(id -u)" = 0 ]; then
  apt-get install -y -qq libatomic1 >/dev/null || { apt-get update -qq && apt-get install -y -qq libatomic1 >/dev/null; }
fi
fetch_tool "$node_pkg" "$node_pkg" "$node_version" "$node_dir" &&
  fetch_tool "@oven/bun-$host_os-$bun_arch" "bun-$host_os-$bun_arch" "$bun_version" "$bun_dir" &&
  ln -sf bun "$bun_dir/bin/bunx" &&
  export PATH="$node_dir/bin:$bun_dir/bin:$PATH"
