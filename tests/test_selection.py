import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
from image_lib import valid_base_update

spec = importlib.util.spec_from_file_location('changed', Path(__file__).resolve().parents[1] / 'scripts/changed-images.py')
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class SelectionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.git('init', '-q')
        self.git('config', 'user.email', 'test@example.invalid')
        self.git('config', 'user.name', 'Test')
        for name in ['first', 'second']:
            p = self.root / 'images' / name / 'Dockerfile'
            p.parent.mkdir(parents=True)
            p.write_text('FROM scratch\n')
        self.base = self.commit()

    def git(self, *args):
        return subprocess.check_output(['git', *args], cwd=self.root, text=True).strip()

    def commit(self):
        self.git('add', '.')
        self.git('commit', '-qm', 'fixture')
        return self.git('rev-parse', 'HEAD')

    def change(self, path):
        p = self.root / path
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text('changed\n')
        return module.changed(self.base, self.commit(), self.root)

    def test_only_changed_image(self):
        self.assertEqual(self.change('images/first/packages.txt'), ['first'])

    def test_base_lock_selects_only_its_image(self):
        self.assertEqual(self.change('images/second/base-image.json'), ['second'])

    def test_common_script_selects_all(self):
        self.assertEqual(self.change('scripts/build.sh'), ['first', 'second'])

    def test_readme_does_not_build(self):
        self.assertEqual(self.change('README.md'), [])

    def test_deleted_image_file_still_selects_image(self):
        self.change('images/first/packages.txt')
        self.base = self.git('rev-parse', 'HEAD')
        (self.root / 'images/first/packages.txt').unlink()
        self.assertEqual(module.changed(self.base, self.commit(), self.root), ['first'])

    def test_initial_push_selects_all(self):
        self.assertEqual(module.changed('0' * 40, self.base, self.root), ['first', 'second'])

    def test_image_smoke_change_is_selected(self):
        self.assertEqual(self.change('images/first/tests/smoke.sh'), ['first'])

    def test_workflow_change_selects_all(self):
        self.assertEqual(self.change('.github/workflows/verify.yml'), ['first', 'second'])


class UpdateGuardTests(unittest.TestCase):
    def setUp(self):
        self.before = {'image': 'ghcr.io/actions/actions-runner', 'tracking_tag': 'latest',
                       'platform': 'linux/amd64', 'digest': 'sha256:' + 'a' * 64}
        self.after = dict(self.before, digest='sha256:' + 'b' * 64)

    def test_digest_only_is_allowed(self):
        self.assertTrue(valid_base_update(self.before, self.after))

    def test_registry_change_is_rejected(self):
        self.after['image'] = 'example.invalid/other/runner'
        self.assertFalse(valid_base_update(self.before, self.after))

    def test_extra_field_is_rejected(self):
        self.after['command'] = 'unexpected'
        self.assertFalse(valid_base_update(self.before, self.after))

    def test_malformed_or_unchanged_digest_is_rejected(self):
        self.assertFalse(valid_base_update(self.before, self.before))
        self.after['digest'] = 'not-a-digest'
        self.assertFalse(valid_base_update(self.before, self.after))


if __name__ == '__main__':
    unittest.main()


class PipelineProfileLockTests(unittest.TestCase):
    def test_exact_profile_lock_and_scope(self):
        from hashlib import sha256
        from urllib.parse import urlparse
        root = Path(__file__).resolve().parents[1] / "images" / "ubuntu-ci-node22-py313-pdf"
        data = (root / "toolchain.lock").read_bytes()
        rows = [line.split() for line in data.decode("ascii").splitlines()]
        self.assertEqual(len(rows), 25)
        self.assertEqual([row[0] for row in rows[:3]], ["node", "python", "pip"])
        self.assertTrue(all(row[0] == "deb" for row in rows[3:]))
        self.assertEqual(len({row[2] for row in rows}), len(rows))
        for kind, digest, name, url in rows:
            self.assertRegex(digest, r"^[0-9a-f]{64}$")
            self.assertRegex(name, r"^[A-Za-z0-9._+-]+$")
            parsed = urlparse(url)
            self.assertEqual(parsed.scheme, "https")
            self.assertEqual(parsed.hostname, {
                "node": "nodejs.org",
                "python": "github.com",
                "pip": "files.pythonhosted.org",
                "deb": "archive.ubuntu.com",
            }[kind])
        self.assertIn(sha256(data).hexdigest(), (root / "tests" / "smoke.sh").read_text())


class NodePnpmProfileLockTests(unittest.TestCase):
    def test_exact_profile_lock_and_scope(self):
        from hashlib import sha256
        from urllib.parse import urlparse
        root = Path(__file__).resolve().parents[1] / "images" / "ubuntu-ci-node26-pnpm"
        data = (root / "toolchain.lock").read_bytes()
        rows = [line.split() for line in data.decode("ascii").splitlines()]
        self.assertEqual([row[0] for row in rows], ["node", "pnpm"])
        self.assertEqual(len({row[2] for row in rows}), 2)
        for kind, digest, name, url in rows:
            self.assertRegex(digest, r"^[0-9a-f]{64}$")
            self.assertRegex(name, r"^[A-Za-z0-9._+-]+$")
            parsed = urlparse(url)
            self.assertEqual(parsed.scheme, "https")
            self.assertEqual(parsed.hostname, {"node": "nodejs.org", "pnpm": "github.com"}[kind])
        self.assertIn(sha256(data).hexdigest(), (root / "tests" / "smoke.sh").read_text())


if __name__ == "__main__":
    unittest.main()


class GoProfileLockTests(unittest.TestCase):
    def test_exact_profile_lock_and_scope(self):
        from hashlib import sha256
        from urllib.parse import urlparse
        root = Path(__file__).resolve().parents[1] / "images" / "ubuntu-ci-go127"
        data = (root / "toolchain.lock").read_bytes()
        rows = [line.split() for line in data.decode("ascii").splitlines()]
        self.assertEqual([row[0] for row in rows], ["go", "gitleaks"])
        self.assertEqual(len({row[2] for row in rows}), 2)
        for kind, digest, name, url in rows:
            self.assertRegex(digest, r"^[0-9a-f]{64}$")
            self.assertRegex(name, r"^[A-Za-z0-9._+-]+$")
            parsed = urlparse(url)
            self.assertEqual(parsed.scheme, "https")
            self.assertEqual(parsed.hostname, {"go": "go.dev", "gitleaks": "github.com"}[kind])
        self.assertIn(sha256(data).hexdigest(), (root / "tests" / "smoke.sh").read_text())


class GoHostedToolcacheLockTests(unittest.TestCase):
    def test_exact_profile_lock_and_base(self):
        from hashlib import sha256
        root = Path(__file__).resolve().parents[1] / "images" / "ubuntu-ci-go1275-toolcache"
        data = (root / "toolchain.lock").read_bytes()
        self.assertEqual(data.decode("ascii").split(), [
            "go", "174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91",
            "go1.27.5.linux-amd64.tar.gz", "https://go.dev/dl/go1.27.5.linux-amd64.tar.gz",
        ])
        self.assertEqual(json.loads((root / "base-image.json").read_text())["image"],
                         "ghcr.io/whitekiwi/images/ubuntu-ci")
        self.assertIn(sha256(data).hexdigest(), (root / "tests" / "smoke.sh").read_text())
