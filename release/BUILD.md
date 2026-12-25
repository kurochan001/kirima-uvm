# Build the archive

[日本語](BUILD.ja.md) · [The page in the archive](README.md) · [Patches](../patches/README.md)

Get the test suite and the official UVM as described for the
[compatible build](../docs/compatible-build.md#build-it-yourself). Then apply
every patch without a macro and pack the result:

```sh
python3 tools/prepare_build.py "$SUITE" release patches/0*.patch
python3 tools/make_release.py "$SUITE" "$SUITE/out/2020.3.2-release.lock" 2020.3.2-1 --output out/dist
```

[`make_release.py`](../tools/make_release.py) stops in these cases:

- The build is in the fix mode, or was changed after `prepare_build.py`.
- It does not hold exactly the patches of this repository.
- A changed official file carries no notice, or a new file names no license.

The archive has no times or user names of the machine. The same Python gives the
same bytes. Another version can compress differently; then compare the unpacked
files.

## Publish a version

1. Update the version, the numbers and the links in [README.md](README.md) and
   [README.ja.md](README.ja.md). The number after the hyphen counts our versions
   of one official release.
2. Build the archive, unpack it, and run a testbench in both modes.
3. Commit, push, and wait for the checks. Tag that commit `v2020.3.2-1`.
4. Create a GitHub release from the tag with the archive and its `.sha256` file.
