# Ubuntu CI Go 1.27.0 profile

A Linux AMD64, non-root Actions runner profile for jobs that already request
Go 1.27.0 and Gitleaks 8.30.1. The general runner package set, upstream base,
default environment, permissions and identity stay unchanged.

The public upstream archives are checksum-pinned in `toolchain.lock`; Go
is installed under `/opt/go-ci/go` and Gitleaks under `/opt/go-ci/bin`.
`/opt/node24-ci` holds Node 24.21.0 (`node/bin`) and pnpm 10.34.6 (`bin`), pinned in
`node24.lock`, so JavaScript jobs in the same pool need no install either.
No project modules, credentials, checkout, database or mutable job caches are
embedded. The Go distribution retains its bundled LICENSE and the Gitleaks
archive LICENSE is installed under `/opt/go-ci/licenses/gitleaks`. Root owns the tree; jobs cannot modify it. Only qualified consumers
add these bin directories to their own job PATH. Jobs without this exact
profile can use their existing pinned setup; do not silently select a different
Go/compiler or scanner version.

The normal verification and manual publisher smoke test the tool versions,
permissions, unchanged PATH, general runner boundary and a trivial offline Go
compile. Application-specific security scans, test coverage and existing caches
remain the consumers' responsibility. This source change does not select the
image for any runner.
