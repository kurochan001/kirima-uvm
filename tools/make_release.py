# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Pack a library built by prepare_build.py into an archive for distribution.

The build must be in the compatible mode, so that a user selects the fix mode
with a macro, and must hold exactly the patches of this repository. The archive
keeps the source, the license and the notices of the official release, and adds
our license, the pages in release/ and KIRIMA.json, which names the official
archive, the patches and their hashes. The official HTML pages are left out.
"""

import argparse
import gzip
import hashlib
import io
import json
import re
import sys
import tarfile
from pathlib import Path

try:
    from tools.prepare_build import digest
except ImportError:  # run as a script from tools/
    from prepare_build import digest

ROOT = Path(__file__).resolve().parent.parent
DIRECTORIES = ("src", "compat")
OFFICIAL = {"LICENSE.txt": "LICENSE.txt", "NOTICE.txt": "NOTICE.txt",
            "DEVIATIONS.md": "DEVIATIONS.md", "README.md": "README.accellera.md"}
OURS = {"LICENSE": "LICENSE-KIRIMA.txt", "release/README.md": "README.md",
        "release/README.ja.md": "README.ja.md"}
NOTICE = b"Modified by Kirima UVM"
TIME = 315532800  # 1980-01-01, so that the same input gives the same bytes


def check(tree, official, lock, patches):
    """Raise ValueError unless the tree may be distributed as our build."""
    if lock.get("mode") != "compat" or lock.get("macros"):
        raise ValueError("the build must be in the compatible mode")
    if digest(tree) != (lock["content_sha256"], lock["files"]):
        raise ValueError(f"{tree} differs from its lock")
    if digest(official)[0] != lock["base_content_sha256"]:
        raise ValueError(f"{official} differs from the official release")
    expected = [{"file": p.name, "sha256": hashlib.sha256(p.read_bytes()).hexdigest()}
                for p in sorted(patches.glob("[0-9]*.patch"))]
    if not expected or lock["patches"] != expected:
        raise ValueError(f"the build does not hold exactly the patches in {patches}")
    for path in sorted(p for p in tree.rglob("*") if p.is_file()):
        name = path.relative_to(tree)
        original, data = official / name, path.read_bytes()
        if not original.is_file():
            if b"SPDX-License-Identifier:" not in data:
                raise ValueError(f"{name} is new and names no license")
        elif original.read_bytes() != data and NOTICE not in data:
            raise ValueError(f"{name} is changed and carries no notice")


def contents(tree, lock, version, root=ROOT):
    """The files of the archive: their names and bytes."""
    files = {}
    for directory in DIRECTORIES:
        for path in (p for p in (tree / directory).rglob("*") if p.is_file()):
            files[path.relative_to(tree).as_posix()] = path.read_bytes()
    for base, names in ((tree, OFFICIAL), (root, OURS)):
        for source, target in names.items():
            files[target] = (base / source).read_bytes()
    record = {"name": "kirima-uvm", "version": version,
              "official": {"version": lock["tag"], "archive": lock["archive"],
                           "archive_sha256": lock["archive_sha256"],
                           "content_sha256": lock["base_content_sha256"]},
              "build_content_sha256": lock["content_sha256"], "patches": lock["patches"]}
    files["KIRIMA.json"] = (json.dumps(record, indent=1) + "\n").encode()
    return files


def pack(files, folder):
    """A gzip-compressed tar archive whose bytes depend only on the files."""
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.PAX_FORMAT) as archive:
        for name in sorted(files):
            entry = tarfile.TarInfo(f"{folder}/{name}")
            entry.size, entry.mtime, entry.mode = len(files[name]), TIME, 0o644
            archive.addfile(entry, io.BytesIO(files[name]))
    return gzip.compress(raw.getvalue(), mtime=TIME)


def release(suite, lock_path, version, output, root=ROOT):
    """Write the archive and its checksum. Return the archive's path and hash."""
    if not re.fullmatch(r"[0-9][0-9.]*-[0-9]+", version):
        raise ValueError("the version is the official one and our number, such as 2020.3.2-1")
    lock = json.loads(lock_path.read_text(encoding="utf-8"))
    if version.rpartition("-")[0] != lock["tag"]:
        raise ValueError(f"the build is based on {lock['tag']}")
    libraries = suite / "third_party/uvm"
    tree = libraries / lock["version"]
    check(tree, libraries / lock["tag"], lock, root / "patches")
    folder = f"kirima-uvm-{version}"
    data = pack(contents(tree, lock, version, root), folder)
    output.mkdir(parents=True, exist_ok=True)
    path, value = output / f"{folder}.tar.gz", hashlib.sha256(data).hexdigest()
    with path.open("xb") as stream:
        stream.write(data)
    with (output / f"{folder}.tar.gz.sha256").open("x", encoding="utf-8") as stream:
        stream.write(f"{value}  {path.name}\n")
    return path, value


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("suite", type=Path, help="kirimasim-uvm-tests checkout that holds the build")
    parser.add_argument("lock", type=Path, help="lock of a compatible build with every patch")
    parser.add_argument("version", help="official version and our number, such as 2020.3.2-1")
    parser.add_argument("--output", type=Path, required=True, help="directory for the archive")
    args = parser.parse_args()
    try:
        path, value = release(args.suite, args.lock, args.version, args.output)
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
    print(f"{path}\n{value}")


if __name__ == "__main__":
    sys.exit(main())
