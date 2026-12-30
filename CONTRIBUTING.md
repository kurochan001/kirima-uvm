# Contributing to Kirima UVM

[日本語](CONTRIBUTING.ja.md) · [Work list](TODO.md) · [Development plan](docs/development-plan.md)

Reports in English or Japanese are welcome. A small example that distinguishes
two readings of a clause is useful even if the cause is still open.

## Reporting a difference

1. Name the test ID or provide a minimal example you wrote. If the case is in
   the [index](docs/failures.csv), include its `task` and `inputs_sha256`.
2. Cite the IEEE 1800.2-2020 clause number. Explain the expected and observed
   behavior in your own words. Include a passing control if available.
3. Give the library and simulator versions, suite revision, command, seed,
   DPI setting and timeout. Replace machine-specific paths with placeholders.

Keep standard text, figures, results, output and diagnostics of commercial
simulators, private designs and credentials out of issues, attachments and
commits. We do not accept results from commercial simulators, not even bare
verdicts, anonymized summaries or results of third parties. Please do not run a
commercial simulator for a report. Use results from open-source simulators such
as Verilator or kirimasim. The [development plan](docs/development-plan.md#commercial-simulators-are-out-of-scope)
gives the reason.
Use the [private reporting instructions](SECURITY.md) for security concerns.

## Proposing a change

- Explain the change and how you checked it. Update English and Japanese
  documentation together. For tool changes, include a small regression test.
- Keep the [original comparison](docs/failures.md) intact. Put new results
  in `out/` and summarize differences by test ID. Keep downloaded UVM sources,
  raw results and waveforms local.
- Run the offline checks from the repository root with Python 3.10 or later.

```sh
python3 -m unittest discover -s tests
git diff --check
```

Contributions use the [project license](LICENSE) (`Apache-2.0 WITH LLVM-exception`).
Identify the source and license of any reused material in the
[third-party notices](THIRD_PARTY_NOTICES.md).
Changes to the official release follow the [patch conventions](patches/README.md).
The lines that a patch contains from that release stay under `Apache-2.0`.

## AI assistance and verification evidence

Follow the [AI policy](AI_POLICY.md). Record AI assistance with `Assisted-by: <tool>:<model and version>`. Do not credit AI as a co-author. Separate changes to existing test expectations from implementation.

Do not run, compare, reverse engineer or inspect commercial simulators or other commercial programs for comparison or verification, or ask others to do so. Do not use or post their output or diagnostics, including third-party results, anonymized summaries, attachments or links. Cite the relevant clause and provide your own minimal example.
