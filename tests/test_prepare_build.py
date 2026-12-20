# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the preparation of a patched library."""

import json
import subprocess
import tempfile
import unittest
from pathlib import Path

from tools.prepare_build import digest, prepare

PATCH = """Clause: example

diff --git a/src/example.svh b/src/example.svh
--- a/src/example.svh
+++ b/src/example.svh
@@ -1,3 +1,3 @@
 first
-{old}
+{new}
 last
"""


class PrepareBuildTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.suite = Path(directory.name) / "suite"
        self.official = self.suite / "third_party/uvm/1.0"
        (self.official / "src").mkdir(parents=True)
        (self.official / "src/example.svh").write_text("first\nold\nlast\n", encoding="utf-8")
        self.content, files = digest(self.official)
        (self.suite / "third_party/uvm.lock").write_text(json.dumps(
            {"version": "1.0", "content_sha256": self.content, "files": files}), encoding="utf-8")
        # A real suite is a Git checkout, where git apply can skip paths silently.
        subprocess.run(["git", "init", "-q", self.suite], check=True)

    def patch(self, name, old, new):
        path = self.suite.parent / name
        path.write_text(PATCH.format(old=old, new=new), encoding="utf-8")
        return path

    def test_no_patches_give_the_official_content(self):
        output, lock = prepare(self.suite, "b0", [])
        self.assertEqual(json.loads(output.read_text(encoding="utf-8")), lock)
        self.assertEqual((lock["version"], lock["content_sha256"], lock["patches"]),
                         ("1.0-b0", self.content, []))

    def test_patches_apply_in_order_and_leave_the_official_copy_alone(self):
        patches = [self.patch("1.patch", "old", "middle"), self.patch("2.patch", "middle", "new")]
        _, lock = prepare(self.suite, "b1", patches)
        tree = self.suite / "third_party/uvm/1.0-b1"
        self.assertEqual((tree / "src/example.svh").read_text(encoding="utf-8"), "first\nnew\nlast\n")
        self.assertEqual((lock["content_sha256"], lock["files"]), digest(tree))
        self.assertEqual([p["file"] for p in lock["patches"]], ["1.patch", "2.patch"])
        self.assertEqual(digest(self.official)[0], self.content)

    def test_a_failed_patch_leaves_no_build(self):
        with self.assertRaisesRegex(ValueError, "does not apply"):
            prepare(self.suite, "b1", [self.patch("1.patch", "absent", "new")])
        self.assertEqual([p.name for p in self.official.parent.iterdir()], ["1.0"])
        self.assertFalse((self.suite / "out").exists())

    def test_rejects_a_changed_library_an_existing_build_and_a_bad_name(self):
        prepare(self.suite, "b0", [])
        for name, message in (("b0", "already exists"), ("../b1", "may contain")):
            with self.subTest(name=name), self.assertRaisesRegex(ValueError, message):
                prepare(self.suite, name, [])
        (self.official / "src/example.svh").write_text("changed\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "differs from the official release"):
            prepare(self.suite, "b1", [])
