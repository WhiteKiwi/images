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

root=/opt/go-ci
test ! -w "$root"
test ! -w "$root/toolchain.lock"
test ! -w "$root/go/bin/go"
test ! -w "$root/bin/gitleaks"
test -s "$root/go/LICENSE"
test -s "$root/licenses/gitleaks/LICENSE"
test "$(stat -c '%u' "$root/go/bin/go")" = 0
test "$(stat -c '%u' "$root/bin/gitleaks")" = 0
test "$(sha256sum "$root/toolchain.lock" | cut -d' ' -f1)" = b428b5093ed19be703ce43d19d7d0f01e69fed3a8ea2413314c6cb6716c1c335
test "$(GOTOOLCHAIN=local "$root/go/bin/go" version)" = 'go version go1.27.0 linux/amd64'
test "$("$root/bin/gitleaks" version)" = 8.30.1
case ":$PATH:" in *:/opt/go-ci/*) exit 1;; esac
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
printf '%s\n' 'package main' 'func main() {}' > "$scratch/main.go"
GOTOOLCHAIN=local GOCACHE="$scratch/cache" "$root/go/bin/go" build -o "$scratch/probe" "$scratch/main.go"
"$scratch/probe"
echo 'Pinned Go/Gitleaks toolchain checks passed.'

root24=/opt/node24-ci
for path in "$root24" "$root24/toolchain.lock" "$root24/node/bin/node" "$root24/bin/pnpm"; do
  test ! -w "$path"
done
test -s "$root24/node/LICENSE"
test "$(sha256sum "$root24/toolchain.lock" | cut -d' ' -f1)" = 34ad5de525dae4933b2fc1287a0030fefc7f91cc0240068892272f9c6ae0e17d
case ":$PATH:" in *:/opt/node24-ci/*) exit 1;; esac
export PATH="$root24/node/bin:$root24/bin:$PATH"
test "$(node --version)" = v24.21.0
cd "$scratch"
printf '%s\n' '{"private":true,"packageManager":"pnpm@10.34.6","scripts":{"check":"node -e 0"}}' > package.json
pnpm run check
echo 'Pinned Node/pnpm toolchain checks passed.'
