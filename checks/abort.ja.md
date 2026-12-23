# M2 ABORT — 中断時のコールバックの順序

[English](abort.md) · [パッチ 0003](../patches/0003-run-test-abort-order.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 の F.7.3.2 は、`die` の手順を次の順に定めています。

1. コア状態を `UVM_CORE_PRE_ABORT` にする。
2. コンポーネント階層の `uvm_component::pre_abort` を下から順に呼ぶ。
3. 登録された `uvm_run_test_callback` の `pre_abort` を呼ぶ（F.6.2.4）。
4. `report_summarize` を呼ぶ。
5. コア状態を `UVM_CORE_ABORTED` にする。
6. `$finish` を呼ぶ。

UVM 2020.3.2 の `uvm_run_test_callback` は、状態が `UVM_CORE_PRE_ABORT` になった時点で、手順1の中で
`core_state_change` から `pre_abort` を呼びます。そのためコールバックがコンポーネントより先に動きます。
公式版の `die` のコメントも、手順3を除いた形で手順を挙げています。

修正モードでは、[0003](../patches/0003-run-test-abort-order.patch) が、通知を受けた run_test コールバックを待たせます。
`die` はコンポーネントのフックの後で、待っているコールバックを通知の順に、`UVM_CORE_PRE_ABORT` のまま呼びます。
順番が来る前に `uvm_run_test_callback::delete` で削除されたコールバックは、公式版の通知と同じく飛ばします。
それ以外の `uvm_core_state_callback` には、これまでどおり状態が変わった時点で通知します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

[固定スイートのテスト](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state.sv)は、
子とその親の `pre_abort` でデータを保存し、コールバックで読みます。公式版ではコールバックが先に動いて `0000` を読みました（`ordered 0`）。
`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ABORT` を定義すると `a55a` を読み、出力が期待値と一致しました。
互換モードのビルドは、`uvm_run_test_callback` を使うスイートの6件すべてで、公式版と同じ `UT:` 行を出しました。

[`abort_controls.sv`](abort_controls.sv) は致命的なレポートから `die` に到達します。
テストの下に `env`、その下にコンポーネント `a` と `b` があります。run_test コールバックを3つ登録し、
致命的なレポートの前に `r3` を削除します。`r1` は自分の `pre_abort` で `r2` を削除し、もう一度 `die` を呼びます。
通常のコア状態コールバック `s` が状態の変化を記録します。

| ライブラリ | 記録 | 誤った状態で動いたフック | 要約の回数 |
|---|---|---:|---:|
| 公式版、互換モード | `Rr1 S:PRE_ABORT Ca Cb Cenv Ctest S:ABORTED` | 0 | 1 |
| 修正モード | `S:PRE_ABORT Ca Cb Cenv Ctest Rr1 S:ABORTED` | 0 | 1 |

どちらでも `r2` と `r3` は動かず、2回目の `die` はすぐに戻りました。どちらの要約も、コンポーネントからの2件と `r1` からの1件の
メッセージを数えており、`report_summarize` はどちらでもコールバックの後に動きました。

Verilator 5.054 で公式版と修正モードのビルドに対照をビルドすると、どちらも kirimasim と同じ3行の `UT:` を出しました。

全件では、4並列、既定シード、`UVM_NO_DPI`、1件900秒を上限に実行しました。0001 から 0003 の互換モードのビルドは、2,829件すべてで公式版と判定・理由が同じでした。
修正モードのビルドが 0001 と 0002 の修正モードのビルドと違ったのは対象のテストだけで、一致に変わりました（一致2,317件、不一致378件、未対応134件）。

## 限界

- コンポーネントの `pre_abort` が run_test コールバックを削除すると、修正モードではそのコールバックを飛ばします。公式版では既に呼ばれています。
- `uvm_coreservice_t::set_core_state` は規格にありません。`die` を使わずに直接 `UVM_CORE_PRE_ABORT` にすると、修正モードでは `die` が動くまでコールバックを呼びません。
- 通知の後に `uvm_run_test_callback::delete` ではなく `uvm_core_state_callback::delete` で削除したコールバックは、そのまま動きます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "a3$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch
done
for lib in 2020.3.2 2020.3.2-a3compat 2020.3.2-a3fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=abort_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/abort_controls.sv | grep '^UT:'
done
```

全件の比較では、`$SUITE/out/a.json` は[準備](../docs/failures.ja.md#再現方法)で取った公式版の実行、`$SUITE/out/c0fix.json` は [C0 の検査](compat.ja.md#再現方法)で取った 0001 と 0002 の修正モードの実行です。
不一致が残るため、全件実行の終了コードは1です。続く比較は0が期待値です。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-a3$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/a3$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/a3compat.json"
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state \
  "$SUITE/out/c0fix.json" "$SUITE/out/a3fix.json"
```
