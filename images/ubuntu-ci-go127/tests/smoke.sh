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
