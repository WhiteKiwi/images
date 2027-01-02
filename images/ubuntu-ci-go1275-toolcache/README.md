# Ubuntu CI Go 1.27.5 hosted toolcache

Opt-in derivative of the exact public general `ubuntu-ci` image. The official
Linux AMD64 Go 1.27.5 archive is pinned by the SHA256 from the
[Go release index](https://go.dev/dl/) and retains its bundled LICENSE. No
project dependencies, credentials, checkout, application state or mutable
shared job cache is included.

The installed path follows the pinned upstream
[setup-go installer](https://github.com/actions/setup-go/blob/924ae3a1cded613372ab5595356fb5720e22ba16/src/installer.ts):
`RUNNER_TOOL_CACHE/go/1.27.5/x64` with sibling `x64.complete`. With
`check-latest: false` the normal action checks the local toolcache first and
adds the selected compiler to that job's PATH. Image default PATH and all
other inherited runner settings are unchanged. Exact compiler versions remain
repository-owned.

The preinstalled version and marker are root-owned and not writable. Sticky,
group-writable toolcache parents allow the ordinary runner to install different
tools or Go versions in its job-local filesystem without replacing the fixed
compiler. No writable persistent toolchain cache is introduced. The manual
publisher smoke tests the exact version, archive lock, permissions (including
replacement denial), other-version allocation, default PATH, runner boundary,
and an offline Go compile. Real ARC setup-go cache-hit and CI acceptance are
separate infra-owned steps; publication does not change any runner pool.
