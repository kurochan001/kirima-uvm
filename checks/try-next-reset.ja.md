# M3 SEQ TRY-NEXT-RESET — 選んだシーケンスが終わった後の try_next_item

[English](try-next-reset.md) · [パッチ 0067](../patches/0067-try-next-item-reset.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 15.5.2.4 によれば、`try_next_item` は使える item がないとき null を返し、`item_done` は返した item に対するものです。
`try_next_item` の調停で選ばれたシーケンスが item を送る前に kill されるか終わると、UVM 2020.3.2 はもう一度調停し、待っているシーケンスがほかになければ、未処理の item の印を立てたまま null を返します。
すると次の `get_next_item` か `try_next_item` は、`item_done` なしに2回呼んだと報告して、item を返しません（グループ L094）。

修正モードでは、[0067](../patches/0067-try-next-item-reset.patch) により、2回目の調停でシーケンスが見つからないとき、`try_next_item` が2つの印を消すので、次の呼び出しは普通に調停します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_TRY_NEXT_RESET` を定義すると期待値と一致しました。

[PUSH-SQR-DONE](push-sqr-done.ja.md) で説明した [`sequencer_flow_controls.sv`](sequencer_flow_controls.sv) では、シーケンスが `try_next_item` の調停で選ばれ、item を送る前に kill されます。
続いて別のシーケンスが値22を送り、ドライバーが `try_next_item` で、2回目の実行では `get_next_item` で、最大5 ns 待って求めます。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| kill の後の `try_next_item` | null | null |
| 続いて `try_next_item` | null と、2回呼んだというエラー | item 22 |
| 続いて `get_next_item` | null と同じエラー | item 22 |
| 2つ目のシーケンスが終わる | いいえ | はい |

互換モードのビルドが、元に戻した変更の役を果たします。
変異を2つ試し、どちらも捉えました。`sequence_item_requested` を消さないと `get_next_item` が来ない item を待ち続け、`get_next_item_called` を消さないとどちらの呼び出しも再びエラーを報告しました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0067 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) の 0001 から 0058 までの修正モードのビルドと比べると、0001 から 0067 までの修正モードのビルドで変わったのは16件だけでした。
14件は一致するようになりました。[KILL-POST-HOOKS](kill-post-hooks.ja.md) の3件、[RESPONSE-REPORT-DEFAULT](response-report-default.ja.md) の2件、[STOP-SEQ-OBJECTION](stop-seq-objection.ja.md) の2件、[PUSH-SQR-DONE](push-sqr-done.ja.md) の3件と、[ARB-USER-ONE](arb-user-one.ja.md)、[SEQ-DEPTH](seq-depth.ja.md)、[ITEM-REPORT-FILTER](item-report-filter.ja.md)、TRY-NEXT-RESET の1件ずつです。
[RESPONSE-DEPTH-CHECK](response-depth-check.ja.md) の2件は期待どおりの行を出しますが、期待するエラーをスイートが宣言していないので失敗します。
一致は2,507件、失敗は174件、未対応は148件でした。
実行に使ったビルドでは、0066 のファイルの注釈の1行が前の言い回しのままでした。これらのパッチから作り直したビルドとの違いはその1行だけです。

## 制限

- 変えたのは `try_next_item` の調停だけです。`get_next_item` はこの経路を通りません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。
このビルドは [RESPONSE-REPORT-DEFAULT](response-report-default.ja.md) から TRY-NEXT-RESET までのページで使います。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v67$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-9]-*.patch \
    patches/006[0-7]-*.patch
done
for top in sequencer_flow_controls seq_item_state_controls; do
  for lib in 2020.3.2 2020.3.2-v67compat 2020.3.2-v67fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/q58fix.json` は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) の 0001 から 0058 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-v67$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/v67$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-v67compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-v67compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-v67compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/v67compat.json"
expect=()
for id in $(awk -F, '$1 == "SEQ" && $2 ~ /^L(017|019|040|043|091|092|094|095)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in $(awk -F, '$1 == "SEQ" && $2 == "L041" {print $3}' docs/failures.csv); do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/q58fix.json" "$SUITE/out/v67fix.json"
```
