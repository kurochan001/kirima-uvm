# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the archive that we distribute."""

import hashlib
import json
import tarfile
import tempfile
import unittest
from pathlib import Path

from tools.make_release import release
from tools.prepare_build import digest


class MakeReleaseTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.base = Path(directory.name)
        self.root, self.suite = self.base / "root", self.base / "suite"
        self.official = self.suite / "third_party/uvm/1.0"
        self.tree = self.suite / "third_party/uvm/1.0-all"
        for tree in (self.official, self.tree):
            for name in ("src/a.svh", "src/b.svh", "compat/c.svh", "docs/html/index.html",
                         "LICENSE.txt", "NOTICE.txt", "DEVIATIONS.md", "README.md"):
                self.write(tree / name, f"official {name}\n")
        self.write(self.tree / "src/a.svh", "// Modified by Kirima UVM in 2026\n")
        self.write(self.tree / "src/kirima/mode.svh", "// SPDX-License-Identifier: X\n")
        for name in ("LICENSE", "release/README.md", "release/README.ja.md",
                     "patches/0001-a.patch", "patches/NOTICE.txt"):
            self.write(self.root / name, f"ours {name}\n")
        self.lock()

    def write(self, path, text):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def lock(self, **changes):
        content, files = digest(self.tree)
        patch = self.root / "patches/0001-a.patch"
        lock = {"version": "1.0-all", "tag": "1.0", "archive": "https://example.com/uvm",
                "archive_sha256": "0" * 64, "content_sha256": content, "files": files,
                "base_content_sha256": digest(self.official)[0], "mode": "compat", "macros": [],
                "patches": [{"file": patch.name,
                             "sha256": hashlib.sha256(patch.read_bytes()).hexdigest()}]}
        self.write(self.base / "lock", json.dumps(lock | changes))

    def release(self, output="out", version="1.0-1"):
        return release(self.suite, self.base / "lock", version, self.base / output, self.root)

    def test_archive_holds_the_library_and_both_licenses(self):
        path, value = self.release()
        self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), value)
        self.assertEqual((self.base / "out/kirima-uvm-1.0-1.tar.gz.sha256").read_text(),
                         f"{value}  kirima-uvm-1.0-1.tar.gz\n")
        with tarfile.open(path) as archive:
            files = {m.name.partition("/")[2]: archive.extractfile(m).read().decode()
                     for m in archive.getmembers()}
        self.assertEqual(set(files), {
            "src/a.svh", "src/b.svh", "src/kirima/mode.svh", "compat/c.svh", "LICENSE.txt",
            "NOTICE.txt", "DEVIATIONS.md", "README.accellera.md", "LICENSE-KIRIMA.txt",
            "README.md", "README.ja.md", "KIRIMA.json"})
        self.assertEqual(files["LICENSE.txt"], "official LICENSE.txt\n")
        self.assertEqual(files["README.accellera.md"], "official README.md\n")
        self.assertEqual(files["LICENSE-KIRIMA.txt"], "ours LICENSE\n")
        self.assertEqual(json.loads(files["KIRIMA.json"])["patches"][0]["file"], "0001-a.patch")

    def test_same_input_gives_the_same_bytes(self):
        self.assertEqual(self.release("one")[1], self.release("two")[1])

    def test_fix_mode_is_refused(self):
        self.lock(mode="fix", macros=["KIRIMA_UVM_FIX_ALL"])
        with self.assertRaisesRegex(ValueError, "compatible mode"):
            self.release()

    def test_changed_tree_is_refused(self):
        self.write(self.tree / "src/b.svh", "edited after the build\n")
        with self.assertRaisesRegex(ValueError, "differs from its lock"):
            self.release()

    def test_changed_official_release_is_refused(self):
        self.write(self.official / "src/b.svh", "edited\n")
        with self.assertRaisesRegex(ValueError, "differs from the official"):
            self.release()

    def test_missing_patch_is_refused(self):
        self.write(self.root / "patches/0002-b.patch", "new\n")
        with self.assertRaisesRegex(ValueError, "exactly the patches"):
            self.release()

    def test_change_without_a_notice_is_refused(self):
        self.write(self.tree / "src/b.svh", "changed\n")
        self.lock()
        with self.assertRaisesRegex(ValueError, "b.svh is changed and carries no notice"):
            self.release()

    def test_new_file_without_a_license_is_refused(self):
        self.write(self.tree / "src/kirima/new.svh", "new\n")
        self.lock()
        with self.assertRaisesRegex(ValueError, "names no license"):
            self.release()

    def test_wrong_version_is_refused(self):
        for version, message in (("2.0-1", "based on 1.0"), ("1.0", "such as")):
            with self.subTest(version), self.assertRaisesRegex(ValueError, message):
                self.release(version=version)

    def test_existing_archive_is_kept(self):
        path, value = self.release()
        with self.assertRaises(FileExistsError):
            self.release()
        self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), value)


if __name__ == "__main__":
    unittest.main()
