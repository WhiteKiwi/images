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

# Exact root-owned toolchain, not a mutable job cache or runner action runtime.
root=/opt/regline-ci
test "$(command -v node)" = "$root/node/bin/node"
test "$(command -v python)" = "$root/python/bin/python"
test "$(command -v pdftotext)" = "$root/poppler/bin/pdftotext"
test "$(node --version)" = v22.24.0
test "$(python --version)" = 'Python 3.13.18'
python -c 'import pip, ssl, sqlite3, zlib, ctypes, site; assert pip.__version__ == "26.2.1"; assert site.ENABLE_USER_SITE'
test ! -w "$root"
test ! -w "$root/toolchain.lock"
test ! -w "$root/node/bin/node"
test ! -w "$root/python/bin/python"
test ! -w "$root/poppler/bin/pdftotext"
test "$(sha256sum "$root/toolchain.lock" | cut -d' ' -f1)" = ee63c114fa8d1085f953897af3608cafeb46c61f72b506715ae23c90dda90982

# Synthetic minimal PDF checks the selected native Poppler binary and libraries.
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
python - "$scratch/profile.pdf" <<'PY'
from pathlib import Path
import sys

stream = b"BT /F1 12 Tf 72 700 Td (CI profile smoke) Tj ET"
objects = [
    b"<< /Type /Catalog /Pages 2 0 R >>",
    b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
    b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    b"<< /Length %d >>\nstream\n" % len(stream) + stream + b"\nendstream",
]
data = bytearray(b"%PDF-1.4\n")
offsets = [0]
for i, obj in enumerate(objects, 1):
    offsets.append(len(data))
    data.extend(b"%d 0 obj\n" % i + obj + b"\nendobj\n")
xref = len(data)
data.extend(b"xref\n0 6\n0000000000 65535 f \n")
for offset in offsets[1:]:
    data.extend(b"%010d 00000 n \n" % offset)
data.extend(b"trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % xref)
Path(sys.argv[1]).write_bytes(data)
PY
pdftotext -v 2>&1 | grep -Fx 'pdftotext version 24.02.0'
pdfinfo "$scratch/profile.pdf" | grep -E '^Pages:[[:space:]]+1$'
pdftotext "$scratch/profile.pdf" - | grep -Fx 'CI profile smoke'
echo 'Pinned toolchain and PDF checks passed.'
