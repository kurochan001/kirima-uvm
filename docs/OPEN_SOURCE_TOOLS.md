# Approved open-source tools and uses for kirima-uvm

[日本語](OPEN_SOURCE_TOOLS.ja.md) · [README](../README.md) · [AI policy](../AI_POLICY.md)

Compare compatible mode with the specified Accellera release. In fix mode explain each intentional change against the standard and keep separate results.

The table distinguishes minimum requirements (≥), pinned versions and examples of tested configurations. Use each tool only for the purpose shown.

| Tool | Approved use | Conditions and limits | Evidence |
| --- | --- | --- | --- |
| Accellera UVM | Provide the baseline for compatibility and performance comparisons. | Identify the release and retain attribution. The baseline does not decide whether a fix conforms to IEEE 1800.2. | [Compatibility](compatible-build.md) · [AI policy](../AI_POLICY.md) |
| kirimasim, Verilator | Run the same testbench with each library and measure loads. | Hold the simulator and inputs fixed within each comparison. Record whether `KIRIMA_UVM_FIX_ALL` was set. | [Compatibility](compatible-build.md) · [README](../README.md) |
| kirimasim-uvm-tests | Check conformance and track regressions between modes. | Separate unsupported tests from mismatches. Keep the suite’s own expectations. | [README](../README.md) |
| Python ≥ 3.12, unittest | Run project checks. | Report the CI scope separately from simulator runs. | [check.yml](../.github/workflows/check.yml) |

## Other uses and source access

For an unlisted tool or a different use, [ask the maintainers](https://github.com/kurochan001/kirima-uvm/issues/new/choose) first. Include the name, version, purpose and proposed evidence. Prior use in CI does not qualify a result as an expected value.

Running a tool grants no permission to inspect or port its source. Keep GPL or LGPL source out of implementation sessions. Follow the [commercial EDA restrictions and approval process](../AI_POLICY.md).
