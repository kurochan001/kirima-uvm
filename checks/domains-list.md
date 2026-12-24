# M3 CORE DOMAINS-LIST — the list of domains

[日本語](domains-list.ja.md) · [Patch 0045](../patches/0045-domains-list-builtin.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 9.4.2.2 says that the list from `uvm_domain::get_domains`
always contains a `common` entry with the common phases and a `uvm` entry with
the run-time phases. UVM 2020.3.2 copies the domains created so far, so
before the common domain is first requested, which `run_test` does, the list
lacks these entries (group L076).

In the fix mode, [0045](../patches/0045-domains-list-builtin.patch) makes
`get_domains` call `get_common_domain` first. That method creates the
`common` and `uvm` domains once, as `run_test` would, and returns the
existing ones after that. Without the macro the official code is compiled
and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_DOMAINS_LIST`. The other 21 suite
tests that use domains gave the same results with the builds of 0001 to 0045
in both modes.

[`domains_list_controls.sv`](domains_list_controls.sv) lists the domains
before anything requests the common domain, after it creates a domain, and
after it calls `get_common_domain`. It then checks that the entries are the
domains that `get_common_domain` and `get_uvm_domain` return. The official
release and the compatible-mode build printed the same lines:

| List | Official release | Fix mode |
|---|---|---|
| First | no entries | `common`, `uvm` |
| After a new domain | `custom_domain`, `uvm` | `common`, `custom_domain`, `uvm` |
| After `get_common_domain` | `common`, `custom_domain`, `uvm` | the same |
| Entries are the domains of the getters | yes | yes |

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- In the fix mode the first call of `get_domains` creates the common phases
  and the UVM schedule, as the first `get_common_domain` does.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "d45$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-d45compat 2020.3.2-d45fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=domains_list_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/domains_list_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
