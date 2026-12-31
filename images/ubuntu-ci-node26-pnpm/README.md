# ubuntu-ci-node26-pnpm

Small independently defined Linux AMD64 non-root Actions runner profile
for compatible Node/pnpm workloads. Same exact pinned upstream base and
ordinary runner isolation as the existing general image; no pool selection,
new resource or shared mutable tool cache is implied.

Current signed Cale and Capa server ordinary PR/main workflows both specify
Node 26.15.1 and pnpm 10.34.6. The successful Capa run 52088960374 observed
the exact Node Linux x64 and standalone pnpm Linux x64 archives. Their
official public archive SHA-256 values, URLs and filenames are in
toolchain.lock, sourced from
[Node release checksums](https://nodejs.org/dist/v26.15.1/SHASUMS256.txt)
and [pnpm release](https://github.com/pnpm/pnpm/releases/tag/v10.34.6).
The root-owned /opt/node-pnpm-ci install is read-only to job users. The image
keeps the general runner PATH unchanged; qualifying jobs explicitly opt in
to those exact tool paths, so unrelated pool jobs retain their normal PATH.

The optional read-only `/opt/mysql-ci` distribution contains MySQL 26.10.0
Linux AMD64 server executable, upstream loader/libraries and shared message
files copied from an exact official image manifest digest. It has no
pre-initialized database, credentials, server process or PATH change.
Consumers must match the exact source-digest marker and version and initialize
fresh disposable data in their own job. The general profile retains its
existing tool paths and unprivileged policy. A cold image pull must be
measured separately from steady-state reuse.

No project source, installed project dependencies, database data, credentials
or cache state is included. Existing per-pool directly supported pnpm package store
and job-private node_modules installation remain unchanged. The image smoke
checks exact executable paths and versions as the ordinary non-root runner,
plus a dependency-free local pnpm script with the exact Node version.
Manual publication builds and smokes once under the existing repository
contract, then publishes that same immutable image.

The shared Sablers pool includes other workload families: selecting this image
requires separately reviewed exact scope and existing resource/network/auth
preservation. No automatic route or release is performed by source merge.
Eligible jobs must verify the exact profile and fall back to ordinary pinned
installation only when the profile is absent. Incompatible present profile is
not accepted. Measure one comparable natural job before/after, including cold
image pull separately and preserve all ordinary test assertions.
