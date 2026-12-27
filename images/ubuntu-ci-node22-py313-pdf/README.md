# ubuntu-ci-node22-py313-pdf

An independently defined, narrow Ubuntu AMD64 Actions runner profile built
from the same pinned official upstream runner and non-root/no-sudo/no-Docker
baseline as the general image. It does not replace the general image
or select any runner pool.

The root-owned installation under /opt/regline-ci is outside mutable job
caches and preserves the exact observed Regline pipeline runtime versions
from successful run 52082557433:

- Node 22.24.0, official Node distribution archive and SHA-256 manifest.
- Python 3.13.18, exact Astral python-build-standalone 20261215 install-only
  stripped GNU Linux AMD64 archive and release asset SHA-256.
- pip 26.2.1, exact official PyPI wheel SHA-256.
- Poppler 24.02.0 and the exact 22 Ubuntu 24.04 deb archives copied from
  pipeline signed afc641d11c822a16871c5eb384c7f0328954d693.
  Each archived dependency is verified before extraction into a fixed
  independent root. pdftotext/pdfinfo wrappers use its library directory.

The complete public URLs, filenames and SHA-256 pins are in
toolchain.lock. Public checksums are sourced from
[Node distribution](https://nodejs.org/dist/v22.24.0/SHASUMS256.txt),
[Python release](https://github.com/astral-sh/python-build-standalone/releases/tag/20261215)
and [PyPI](https://pypi.org/project/pip/26.2.1/).
No project source, project dependencies, mutable databases, credentials
or cache data are included. Requirements remain per-job with the approved
package download cache; job-owned home/user install remains writable.

Ordinary source PR/main verification is static. The existing manual publisher
builds once, verifies the actual non-root image and synthetic one-page PDF,
and publishes that exact tested image. Its immutable GHCR digest, visibility
and actual configured imageID must be accepted separately by the Infra
operator before a workload selects it. Existing cache PVC and resource caps
are unaffected. A measured cold/warm representative pipeline run must compare
the setup/actual test writes independently of cache relocation.
