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
An additional optional Node 24.21.0 Linux AMD64 archive is installed under
`/opt/node24-ci/node`, independently pinned with the official release
[checksum](https://nodejs.org/dist/v24.21.0/SHASUMS256.txt) in `node24.lock`.
The full upstream archive and its license/notices are retained. This path
does not replace Node26 or change any default PATH. Only exact-compatible
consumers can opt into it with the existing standalone pnpm 10.34.6.
Absent profile retains pinned normal setup; incompatible version never
silently substitutes another Node version.

No project source, dependency install, database, credentials or cache
state is included. Existing per-pool directly supported pnpm package store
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
