#!/usr/bin/env bash
set -euo pipefail

test "$(id -u)" -ne 0
if command -v sudo >/dev/null 2>&1; then
  echo 'sudo must not be installed' >&2
  exit 1
fi
for binary in docker dockerd; do
  if command -v "$binary" >/dev/null 2>&1; then
    echo "$binary must not be installed" >&2
    exit 1
  fi
done
test ! -S /var/run/docker.sock
./bin/Runner.Listener --version
for binary in git curl python3 gcc g++ make tar gzip unzip zstd jq; do
  command -v "$binary" >/dev/null
done
git --version
python3 --version
gcc --version | head -n 1
for directory in "$HOME" /home/runner/_work "$RUNNER_TOOL_CACHE"; do
  scratch=$(mktemp "$directory/.image-smoke.XXXXXX")
  rm -f "$scratch"
done
echo 'Image smoke checks passed.'

# Exact non-writable toolchain used by compatible workload families.
root=/opt/node-pnpm-ci
export PATH="$root/node/bin:$root/bin:$PATH"
test "$(command -v node)" = "$root/node/bin/node"
test "$(command -v pnpm)" = "$root/bin/pnpm"
test "$(node --version)" = v26.15.1
test "$(pnpm --version)" = 10.34.6
test ! -w "$root"
test ! -w "$root/toolchain.lock"
test ! -w "$root/node/bin/node"
test ! -w "$root/bin/pnpm"
test "$(sha256sum "$root/toolchain.lock" | cut -d' ' -f1)" = 0b4d5c40bce900380ab41b30bedc0e463aa326ac69ce59b15c56e144224d2588

# No network or project dependencies: exercise the pinned pnpm binary and
# selected external Node runtime with a fresh task-owned script package.
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"
printf '%s\n' '{"private":true,"packageManager":"pnpm@10.34.6","scripts":{"check":"node check.js"}}' > package.json
printf '%s\n' 'if (process.version !== "v26.15.1") process.exit(1)' > check.js
# The shell script uses a simple existing command; no package download.
pnpm run check
echo 'Pinned Node/pnpm toolchain checks passed.'

# A compatible consumer can opt into Node24; the primary profile stays unchanged.
root24=/opt/node24-ci
test ! -w "$root24"
test ! -w "$root24/toolchain.lock"
test ! -w "$root24/node/bin/node"
test -s "$root24/node/LICENSE"
test "$(sha256sum "$root24/toolchain.lock" | cut -d' ' -f1)" = 15b2c96365483ac0ba3b562183cf509cef25bc2d29a7cbc92ecaedbeb1ed877a
test "$("$root24/node/bin/node" --version)" = v24.21.0
export PATH="$root24/node/bin:/opt/node-pnpm-ci/bin:$PATH"
test "$(command -v node)" = "$root24/node/bin/node"
test "$(pnpm --version)" = 10.34.6
printf '%s\n' 'if (process.version !== "v24.21.0") process.exit(1)' > check.js
pnpm run check
echo 'Optional pinned Node24 toolchain checks passed.'
