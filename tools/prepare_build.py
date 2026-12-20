# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Copy the official library in a suite checkout, apply patches and write a lock.

With no patches the copy is identical to the official release. Run the suite on
the result with its tools/run_with_uvm.py and the lock that this tool names.
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def digest(tree):
    """The content digest and file count, as in the suite's fetch_uvm.py."""
    files = sorted(p for p in tree.rglob("*") if p.is_file())
    total = hashlib.sha256()
    for path in files:
        total.update(path.relative_to(tree).as_posix().encode() + b"\0")
        total.update(hashlib.sha256(path.read_bytes()).digest())
    return total.hexdigest(), len(files)


def apply(patch, tree):
    """Apply one patch and fingerprint the exact bytes passed to Git."""
    before = digest(tree)
    data = patch.read_bytes()
    # Inside a repository, git apply silently skips paths outside the current
    # directory. Stop it from finding the checkout that contains the tree.
    environment = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    environment["GIT_CEILING_DIRECTORIES"] = str(tree.parent)
    result = subprocess.run(["git", "apply", "-p1", "--whitespace=nowarn", "-"],
                            cwd=tree, env=environment, capture_output=True, input=data)
    if result.returncode:
        detail = result.stderr.decode(errors="replace").strip()
        raise ValueError(f"{patch.name} does not apply: {detail}")
    if digest(tree) == before:
        raise ValueError(f"{patch.name} changes nothing")
    return {"file": patch.name, "sha256": hashlib.sha256(data).hexdigest()}


def prepare(suite, name, patches):
    """Create the library and its lock. Return the lock path and contents."""
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", name):
        raise ValueError("the name may contain lowercase letters, digits and hyphens")
    suite = suite.resolve()
    patches = [p.resolve() for p in patches]
    lock = json.loads((suite / "third_party/uvm.lock").read_text(encoding="utf-8"))
    libraries = suite / "third_party/uvm"
    official = libraries / lock["version"]
    version = f"{lock['version']}-{name}"
    target, output = libraries / version, suite / "out" / f"{version}.lock"
    for path in (target, output):
        if path.exists():
            raise ValueError(f"{path} already exists")
    with tempfile.TemporaryDirectory(dir=libraries, prefix=".prepare-") as directory:
        tree = Path(directory).resolve() / version
        shutil.copytree(official, tree)
        if digest(tree) != (lock["content_sha256"], lock["files"]):
            raise ValueError(f"{official} differs from the official release")
        applied = [apply(patch, tree) for patch in patches]
        content, files = digest(tree)
        lock.update(version=version, content_sha256=content, files=files,
                    base_content_sha256=lock["content_sha256"], patches=applied)
        # Keep the build temporary until its lock is written and closed.
        output.parent.mkdir(exist_ok=True)
        stream = output.open("x", encoding="utf-8")
        try:
            with stream:
                stream.write(json.dumps(lock, indent=1) + "\n")
            tree.rename(target)
        except BaseException:
            output.unlink(missing_ok=True)
            raise
    return output, lock


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("suite", type=Path, help="kirimasim-uvm-tests checkout with the library fetched")
    parser.add_argument("name", help="suffix of the new library version, such as b0")
    parser.add_argument("patches", nargs="*", type=Path, help="patch files in the order of application")
    args = parser.parse_args()
    try:
        output, lock = prepare(args.suite, args.name, args.patches)
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
    same = lock["content_sha256"] == lock["base_content_sha256"]
    print(f"{lock['version']}: {len(lock['patches'])} patches, "
          f"{'identical to' if same else 'differs from'} the official release")
    print(output)


if __name__ == "__main__":
    sys.exit(main())
