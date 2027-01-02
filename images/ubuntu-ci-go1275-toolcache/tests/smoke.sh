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

root=/opt/hostedtoolcache
version="$root/go/1.27.5"
target="$version/x64"
test "$RUNNER_TOOL_CACHE" = "$root"
test -f "$target.complete"
test -s "$target/LICENSE"
test ! -w "$version"
test ! -w "$target"
test ! -w "$target/bin/go"
test ! -w "$target.complete"
test ! -w /usr/local/share/whitekiwi/go1275-toolchain.lock
test "$(stat -c '%u' "$version")" = 0
test "$(stat -c '%u' "$root/go")" = 0
test "$(stat -c '%a' "$root/go")" = 1775
test "$(stat -c '%a' "$root")" = 1775
if mv "$version" "$root/go/.replaced-go-probe" 2>/dev/null; then
  echo 'Runner could replace root-owned toolcache version.' >&2; exit 1
fi
if mv "$root/go" "$root/.replaced-toolcache-probe" 2>/dev/null; then
  echo 'Runner could replace root-owned toolcache.' >&2; exit 1
fi
other=$(mktemp -d "$root/go/.other-version.XXXXXX")
rmdir "$other"
case ":$PATH:" in *:/opt/hostedtoolcache/go/*) exit 1;; esac
test "$(GOTOOLCHAIN=local "$target/bin/go" version)" = 'go version go1.27.5 linux/amd64'
test "$(GOTOOLCHAIN=local "$target/bin/go" env GOROOT)" = "$target"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
printf '%s\n' 'package main' 'func main() {}' > "$scratch/main.go"
GOTOOLCHAIN=local GOCACHE="$scratch/cache" "$target/bin/go" build -o "$scratch/probe" "$scratch/main.go"
"$scratch/probe"
echo 'Immutable hosted Go toolcache checks passed.'
test "$(sha256sum /usr/local/share/whitekiwi/go1275-toolchain.lock | cut -d' ' -f1)" = 5a3b3b00e8992a93c09686a8d69de388ec871592b2ba1df26f540d1cd8c818a2
