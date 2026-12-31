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

# Pinned MySQL binary and loader are selected only by qualifying job code.
mysql_root=/opt/mysql-ci
test ! -w "$mysql_root"
test ! -w "$mysql_root/source-digest"
test ! -w "$mysql_root/usr/sbin/mysqld"
test ! -w "$mysql_root/usr/lib64"
test "$(cat "$mysql_root/source-digest")" = sha256:5e60d95b45a56d030c67afb4510ab8d22cd8f6d2e6c8acb1b514db6b235163d7
"$mysql_root/usr/lib64/ld-linux-x86-64.so.2" \
  --library-path "$mysql_root/usr/lib64:$mysql_root/usr/lib64/mysql/private" \
  "$mysql_root/usr/sbin/mysqld" --no-defaults --version | grep -F '26.10.0'
# Fresh isolated datadir: no prepared mutable database state survives the build.
db=$(mktemp -d "$scratch/mysql.XXXXXXXX")
mysql_server() {
  "$mysql_root/usr/lib64/ld-linux-x86-64.so.2" \
    --library-path "$mysql_root/usr/lib64:$mysql_root/usr/lib64/mysql/private" \
    "$mysql_root/usr/sbin/mysqld" --no-defaults \
    --basedir="$mysql_root/usr" --plugin-dir="$mysql_root/usr/lib64/mysql/plugin" \
    --lc-messages-dir="$(echo "$mysql_root"/usr/share/mysql-*)" \
    --datadir="$db/data" --log-error="$db/mysqld.log" --secure-file-priv=NULL "$@"
}
mysql_server --initialize-insecure
echo 'Pinned disposable MySQL toolchain checks passed.'
