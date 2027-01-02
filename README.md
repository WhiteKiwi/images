# WhiteKiwi images

Public container image definitions, smoke tests, and image build automation.

| Image | Contract | Platform |
| --- | --- | --- |
| [ubuntu-ci](images/ubuntu-ci/README.md) | General-purpose non-root Actions runner; no sudo or Docker | `linux/amd64` |
| [ubuntu-ci-node22-py313-pdf](images/ubuntu-ci-node22-py313-pdf/README.md) | Small pinned Node/Python/Poppler toolchain profile for eligible pipeline jobs | `linux/amd64` |
| [ubuntu-ci-node26-pnpm](images/ubuntu-ci-node26-pnpm/README.md) | Small pinned Node/pnpm profile for compatible ordinary server jobs | `linux/amd64` |
| [ubuntu-ci-go127](images/ubuntu-ci-go127/README.md) | Pinned Go 1.27.0, Gitleaks 8.30.1, Node 24.21.0 and pnpm 10.34.6 profile for compatible jobs | `linux/amd64` |
| [ubuntu-ci-go1275-toolcache](images/ubuntu-ci-go1275-toolcache/README.md) | Immutable Go 1.27.5 hosted toolcache on pinned general runner | `linux/amd64` |

## Repository layout

Each `images/<name>/` owns its Dockerfile, package list, upstream base pin, documentation and smoke tests. `docker-bake.hcl` owns build targets. Shared scripts are used by both Docker Desktop and GitHub Actions. Actual ARC/K3s deployments, proxy rules, volumes and credentials remain in private infrastructure configuration.

Image-local changes select only that image. Shared scripts, workflows, Bake or build-context policy changes select all image definitions. Ordinary PR/main verification checks the source/catalog without building. Add new image definitions and Bake targets together; the hosted Go toolcache profile derives from a pinned published general runner rather than rebuilding its packages.

## Build and verify locally

From a committed checkout with Docker Desktop running:

```sh
bash scripts/build.sh ubuntu-ci whitekiwi/ubuntu-ci:local
bash scripts/verify.sh ubuntu-ci whitekiwi/ubuntu-ci:local
python3 -m unittest discover -s tests -v
```

`BUILDX_BUILDER` optionally selects an existing builder. Credentials are not needed to build or verify the public base. Build and verification receipts are temporary local `.build/` files and are excluded from Git. Publishing refuses an image whose ID differs from the verified build receipt.

## CI and publication

Ordinary PR/main runs use read-only unit, catalog and Bake-plan checks; main merges do not build or publish images automatically. Dispatch **Publish images** explicitly on main using the exact current verified signed main commit and, optionally, an exact catalog `image_name`. An optional previous ancestor `base_sha` selects changed images; the explicit image must belong to that selection. The selected image is built and smoke-tested once in the publication run, using repository-owned workflow `GITHUB_TOKEN` package-write access only in the image job, then the exact verified image is pushed without rebuilding. Explicit **Verify images** dispatch remains available for protected base-update qualification, not part of every ordinary PR.

Published references use `ghcr.io/whitekiwi/images/<name>:build-<run-id>-<attempt>`. Source commit, pinned upstream reference and final registry digest are recorded in image metadata and the Actions publication summary. After explicit publication, the current main build is also tagged `latest`. Promotion checks main immediately before tagging and skips a source that is already stale. The publish workflow serializes runs, preventing an older queued run from overwriting a newer publication. Main may advance during a registry push; the next explicit successful publication then replaces `latest`. Ephemeral runners may use `latest` with explicit `imagePullPolicy: Always`: each new container resolves the current tag, reusing cached layers. Existing running containers are not restarted by a tag update. Keep unique build tags and digest receipts for manual recovery; dedicated rollback automation and registry cleanup are deferred. New GHCR packages initially default to Private; the owner must explicitly make the intended image packages Public before anonymous consumers can pull them.

## Base image updates

`Check base images` runs once daily at approximately 06:23 Asia/Seoul (21:23 UTC), or manually. GitHub schedules may be delayed. It resolves the selected platform of each tracked public base and compares its digest with `base-image.json`. Unchanged bases do not trigger builds. A changed base produces a commit on `automation/base-images`, opens/updates a PR, and explicitly dispatches `Verify images` on that branch.

Automatic merging is **off unless repository variable `AUTO_MERGE_BASE_UPDATES=true` is set**. When enabled, the default-branch merge workflow only accepts a repository-owned, successful verification run for the current bot-created update PR. It checks that the branch is based on current main, only existing base lock files changed, and only their digest values changed. It merges the exact tested head and explicitly dispatches publication for the merge commit. General code/package/workflow changes are never automatically merged by this mechanism.

Explicit dispatch is required because ordinary events created using `GITHUB_TOKEN` do not start another workflow. If checks, merging or publication fail, the workflow fails visibly and no deployment is performed. A stale update branch must be refreshed and reverified. Automatic publication and actual cluster activation are separate responsibilities.

The repository must permit Actions to create PRs for the scheduled updater. The initial implementation does not add a weekly APT refresh, registry cleanup, or Kubernetes deployment automation.

## Operator controls

The daily updater can also be started with `gh workflow run update-base.yml --repo WhiteKiwi/images`. A manual poll with unchanged upstream digests completes without opening a PR or rebuilding an image.

`AUTO_MERGE_BASE_UPDATES` is a repository Actions variable, initially `false`. Leaving it false still allows update PR creation and verification; the owner then merges the PR. Setting it to `true` enables only the guarded digest-update merge path described above. Verify build/publication and review the merge guard before changing this switch.

Ordinary PR/main runs, including README-only changes, run selector/unit and Bake catalog validation with the final `verify` result; image builds are not part of that ordinary gate. Merge alone does not publish.
