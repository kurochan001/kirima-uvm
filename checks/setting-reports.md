# M3 CORE SETTING-REPORTS — two messages about settings

[日本語](setting-reports.ja.md) · [Patch 0131](../patches/0131-default-sequence-error.patch) · [Patch 0133](../patches/0133-quit-count-warning.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

- **Default sequences** ([0131](../patches/0131-default-sequence-error.patch),
  `DEFAULT_SEQ_ERROR`): IEEE 1800.2-2020 15.3.5 wants an error message if the
  object that the factory creates for a default sequence is not a sequence. UVM
  2020.3.2 starts nothing, as the clause says, but reports only a warning, whose
  text also holds a stray `%s`.
- **Quit count** ([0133](../patches/0133-quit-count-warning.patch),
  `QUIT_COUNT_WARNING`): G.2.6 wants a warning if user code changes the maximum
  quit count after `+UVM_MAX_QUIT_COUNT` has fixed it. The official report
  server ignores the change, as the clause says, but reports only an info.

In the fix mode the first message is an error and the second a warning. Both
keep their ids, and the second also keeps its text.

## Results on 25 December 2026

Three tests of the suite check these messages, but the ledger lists them for
Verilator only. With Verilator 5.054 on macOS arm64 with the seeds 1 and 73, the
test of the quit count fails with the official release and the compatible-mode
build and passes with the fix build.

The two tests of default sequences (`uvm_object` and `uvm_sequence_item` as the
type) print every expected line with the fix build. **The suite still counts
them as failures**, because its runner accepts only the errors that a test
declares and these tests do not declare this one.

[`setting_report_controls.sv`](setting_report_controls.sv) gives six sequencers
a default sequence of a sequence type, an item type, null, an instance, none at
all, and an item type that the factory replaces by a sequence. Then it fixes the
quit count and tries to change it twice. Only the severities and the text of the
first message differed from the official release: one error instead of the
warning, and two warnings instead of infos. The sequencers with a valid sequence
ran it, and the count stayed the same. The compatible-mode build printed the
same lines as the official release. kirimasim 0.7.2 and Verilator agreed.

The compatible-mode build serves as the reverted change. We also broke the fixes
in three ways: a warning for the default sequence, both messages for it, and an
info for the quit count. The output changed each time.

[The page of 0135](config-field.md#full-suite) has the full suite.

## Limits

- An error counts for `+UVM_MAX_QUIT_COUNT` and can end a run that a warning did
  not end.
