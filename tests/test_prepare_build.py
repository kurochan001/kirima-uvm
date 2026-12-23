# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the preparation of a patched library."""

import hashlib
import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from tools.prepare_build import MODE_FILE, digest, prepare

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

MODE = """Kind: fix

diff --git a/src/kirima/mode.svh b/src/kirima/mode.svh
new file mode 100644
--- /dev/null
+++ b/src/kirima/mode.svh
@@ -0,0 +1,3 @@
+`ifndef KIRIMA_UVM_MODE_SVH
+`define KIRIMA_UVM_MODE_SVH
+`endif
diff --git a/src/kirima/fix_example.svh b/src/kirima/fix_example.svh
new file mode 100644
--- /dev/null
+++ b/src/kirima/fix_example.svh
@@ -0,0 +1 @@
+`include "kirima/mode.svh"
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

    def longer(self):
        path = self.suite.parent / "longer.patch"
        path.write_text(PATCH.format(old="old", new="new\n+more").replace("+1,3", "+1,4"),
                        encoding="utf-8")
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

    def test_hash_matches_the_patch_even_if_edited_after_application(self):
        patch = self.patch("1.patch", "old", "new")
        expected = hashlib.sha256(patch.read_bytes()).hexdigest()
        run = subprocess.run

        def apply_then_edit(*args, **kwargs):
            result = run(*args, **kwargs)
            patch.write_text("edited", encoding="utf-8")
            return result

        with mock.patch("subprocess.run", side_effect=apply_then_edit):
            _, lock = prepare(self.suite, "b1", [patch])
        self.assertEqual(lock["patches"], [{"file": patch.name, "sha256": expected}])

    def test_checks_the_actual_copy_before_applying_patches(self):
        def altered_copy(source, target):
            shutil.copytree(source, target)
            (target / "src/example.svh").write_text("changed", encoding="utf-8")

        with mock.patch("tools.prepare_build.shutil") as files:
            files.copytree.side_effect = altered_copy
            with self.assertRaisesRegex(ValueError, "differs from the official release"):
                prepare(self.suite, "b0", [])

    def test_lock_failure_leaves_no_build_and_allows_retry(self):
        out = self.suite / "out"
        out.write_text("occupied", encoding="utf-8")
        with self.assertRaises(OSError):
            prepare(self.suite, "b0", [])
        self.assertEqual(out.read_text(encoding="utf-8"), "occupied")
        out.unlink()
        prepare(self.suite, "b0", [])

    def test_failed_rename_leaves_no_lock(self):
        with mock.patch.object(Path, "rename", side_effect=OSError("rename failed")):
            with self.assertRaisesRegex(OSError, "rename failed"):
                prepare(self.suite, "b0", [])
        self.assertFalse((self.suite / "out/1.0-b0.lock").exists())
        self.assertEqual([p.name for p in self.official.parent.iterdir()], ["1.0"])

    def test_rejects_a_changed_library_an_existing_build_and_a_bad_name(self):
        prepare(self.suite, "b0", [])
        for name, message in (("b0", "already exists"), ("../b1", "may contain")):
            with self.subTest(name=name), self.assertRaisesRegex(ValueError, message):
                prepare(self.suite, name, [])
        (self.official / "src/example.svh").write_text("changed\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "differs from the official release"):
            prepare(self.suite, "b1", [])

    def test_compatible_mode_defines_nothing(self):
        mode = self.suite.parent / "mode.patch"
        mode.write_text(MODE, encoding="utf-8")
        _, lock = prepare(self.suite, "c", [mode])
        self.assertEqual((lock["mode"], lock["macros"]), ("compat", []))
        text = (self.suite / "third_party/uvm/1.0-c" / MODE_FILE).read_text(encoding="utf-8")
        self.assertNotIn("KIRIMA_UVM_FIX", text)

    def test_fix_mode_defines_all_fixes_or_the_selected_ones(self):
        mode = self.suite.parent / "mode.patch"
        mode.write_text(MODE, encoding="utf-8")
        for name, fixes, macros in (("all", [], ["KIRIMA_UVM_FIX_ALL"]),
                                    ("one", ["EXAMPLE"], ["KIRIMA_UVM_FIX_EXAMPLE"])):
            with self.subTest(name=name):
                _, lock = prepare(self.suite, name, [mode], "fix", fixes)
                self.assertEqual((lock["mode"], lock["macros"]), ("fix", macros))
                text = (self.suite / f"third_party/uvm/1.0-{name}" / MODE_FILE).read_text(encoding="utf-8")
                self.assertEqual(text, "`ifndef KIRIMA_UVM_MODE_SVH\n`define KIRIMA_UVM_MODE_SVH\n"
                                 + f"`define {macros[0]}\n`endif\n")
                self.assertEqual((lock["content_sha256"], lock["files"]),
                                 digest(self.suite / f"third_party/uvm/1.0-{name}"))

    def test_rejects_an_impossible_mode(self):
        mode = self.suite.parent / "mode.patch"
        mode.write_text(MODE, encoding="utf-8")
        for patches, mode_name, fixes, message in (
                ([], "fix", [], "needs a patch that provides"),
                ([mode], "compat", ["EXAMPLE"], "needs --mode fix"),
                ([mode], "fix", ["OTHER"], "no patch provides"),
                ([mode], "fix", ["example"], "capitals"),
                ([mode], "fast", [], "unknown mode")):
            with self.subTest(fixes=fixes, mode=mode_name), self.assertRaisesRegex(ValueError, message):
                prepare(self.suite, "b1", patches, mode_name, fixes)
        self.assertEqual([p.name for p in self.official.parent.iterdir()], ["1.0"])

    def test_rejects_a_patch_that_moves_lines(self):
        with self.assertRaisesRegex(ValueError, "moves message lines: src/example.svh: 3 lines became 4"):
            prepare(self.suite, "b1", [self.longer()])
        self.assertFalse((self.suite / "out/1.0-b1.lock").exists())
