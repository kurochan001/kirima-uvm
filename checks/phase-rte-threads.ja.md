# M3 CORE PHASE-RTE-THREADS — phase_ready_to_end で作ったスレッド

[English](phase-rte-threads.md) · [パッチ 0055](../patches/0055-phase-ready-to-end-threads.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 13.1.4.3 によれば、`phase_started`、`phase_ready_to_end`、`phase_ended` のコールバックで作ったスレッドは、フェーズが終わっても影響を受けません。
UVM 2020.3.2 は、タスクフェーズの `phase_ready_to_end` を、フェーズの終わりを待つ fork の中から呼び、その fork を `disable fork` で終えます。このとき、コールバックが作ったスレッドもすべて消えます（グループ L090）。

修正モードでは、[0055](../patches/0055-phase-ready-to-end-threads.patch) により、その fork の隣に補助のプロセスを1つ置きます。
fork は補助のプロセスに `phase_ready_to_end` を呼ばせ、呼び出しが戻るまで待ちます。コールバックで作ったスレッドは補助のプロセスに属するので、動き続けます。
補助のプロセスは fork が終わった後に止まります。コールバックは今までと同じ時刻に動き、フェーズのタスクで作ったスレッドは今までどおりフェーズとともに終わります。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PHASE_RTE_THREADS` を定義すると期待値と一致しました。
`phase_ready_to_end`、フェーズのジャンプ、フェーズホッパーを使うスイートのほかの224件は、0001 から 0055 までの互換モードのビルドでは公式版と、修正モードのビルドでは 0001 から 0051 までのものと同じ結果でした。

[`phase_rte_threads_controls.sv`](phase_rte_threads_controls.sv) では、タスクフェーズ `pre_reset` の各コールバックが、4 ns 待つスレッドを作ります。
`phase_ready_to_end` は1回目の呼び出しで objection を上げ、2 ns 後に下ろすので、2回呼ばれます。フェーズのタスクも、10 ns 待つスレッドを作ります。
公式版と互換モードのビルドは同じ行を出しました。

| スレッド | 公式版 | 修正モード |
|---|---|---|
| `phase_started` から | 4 で終わる | 同じ |
| 1 に呼ばれた1回目の `phase_ready_to_end` から | 終わらない | 5 で終わる |
| 3 に呼ばれた2回目の `phase_ready_to_end` から | 終わらない | 7 で終わる |
| `phase_ended` から | 7 で終わる | 同じ |
| フェーズのタスクから | 終わらない | 同じ |

関数フェーズ `end_of_elaboration` は、どちらのビルドでも `phase_ready_to_end` を呼びませんでした。

互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を2つ試しました。呼び出しを fork の中に戻すと `phase_ready_to_end` のスレッドが終わらなくなり、この変異は捉えました。
fork が補助のプロセスを待たないようにした変異では、行は変わりませんでした。fork は呼び出しの直後に NBA 領域まで待ち、補助のプロセスはその前に動くので、この検査では2つを区別できません。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0058 までの全件比較の結果は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) にあります。

## 制限

- タスクフェーズの `phase_ready_to_end` は、フェーズの終わりを待つプロセスではなく、補助のプロセスで動くようになります。コールバックの中で `process::self()` をほかのプロセスと比べるコードは、別のプロセスを見ます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p55$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-p55compat 2020.3.2-p55fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_rte_threads_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_rte_threads_controls.sv | grep '^UT:'
done
```

0001 から 0058 までの全件比較の手順は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) にあります。
