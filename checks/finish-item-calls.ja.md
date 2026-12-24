# M3 SEQ FINISH-ITEM-CALLS — finish_item が呼ぶシーケンスのメソッド

[English](finish-item-calls.md) · [パッチ 0058](../patches/0058-finish-item-sequence-calls.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.2.6.3 によれば、`finish_item` は `mid_do` を呼び、続いてこのシーケンスの `send_request` を `rerandomize` 0 で、このシーケンスの `wait_for_item_done` を item のトランザクション番号で呼び、最後に `post_do` を呼びます。
UVM 2020.3.2 は、シーケンサーの `send_request` と `wait_for_item_done` を、トランザクション番号 -1 で直接呼びます。
シーケンスの2つのメソッドを上書きしても呼ばれず、待ちはシーケンスのどの item の完了でも終わります（グループ L012）。

修正モードでは、[0058](../patches/0058-finish-item-sequence-calls.patch) により、item のシーケンサーがシーケンスのシーケンサーと同じとき、`finish_item` はシーケンスの `send_request(item, 0)` と `wait_for_item_done(item.get_transaction_id())` を呼びます。
これらのメソッドは同じシーケンサーに届きます。シーケンサーは item を受け取るときにトランザクション番号を付けるので、待ちはその item に対するものになります。
シーケンスの2つのメソッドはいつもシーケンスのシーケンサーを使うので、別のシーケンサーへ送る item は、公式版と同じく直接そちらへ送ります。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FINISH_ITEM_CALLS` を定義すると期待値と一致しました。

[START-ITEM-ERROR](start-item-error.ja.md) で説明した [`seq_item_controls.sv`](seq_item_controls.sv) は、plusarg なしでは、値10と11の item をシーケンスのシーケンサーへ、値20の item を2つ目のシーケンサーへ送ります。
シーケンスの上書きしたメソッドが、呼ばれた回数とトランザクション番号を記録します。
公式版と互換モードのビルドは同じ行を出しました。

| 観察 | 公式版 | 修正モード |
|---|---|---|
| `mid_do` の回数 | 3 | 同じ |
| シーケンスの `send_request` の回数と、`rerandomize` 1 の有無 | 0、なし | 2、なし |
| シーケンスの `wait_for_item_done` の回数と番号 | なし | 2：1 と 2 |
| 2つのドライバーが受け取った値 | 10 と 11、20 | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を3つ試し、どれも捉えました。いつもシーケンサーの `send_request` を使うとシーケンスの回数が0になり、待ちに -1 を渡すと番号が -1 になり、2つ目のシーケンサーにもシーケンスの `send_request` を使うと、その item が1つ目のシーケンサーへ行って実行が終わりませんでした。
Verilator 5.054 も、4つの場面のすべてで公式版と修正モードのビルドについて kirimasim と同じ行を出し、公式版を同じ null の参照で止めました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0058 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[PHASE-WAIT](phase-wait.ja.md#全件比較) の 0001 から 0051 までの修正モードのビルドと比べると、0001 から 0058 までの修正モードのビルドで変わったのは15件だけで、15件とも一致するようになりました。
[OBJECTION-TOTALS](objection-totals.ja.md) の1件、[TR-BEGIN-RECORD](tr-begin-record.ja.md) の2件、[TLM2-PT-BW](tlm2-pt-bw.ja.md) の1件、[PHASE-RTE-THREADS](phase-rte-threads.ja.md) の1件、[START-ITEM-ERROR](start-item-error.ja.md) の3件、[FINISH-ITEM-CHECK](finish-item-check.ja.md) の3件、FINISH-ITEM-CALLS の4件です。
一致は2,493件、失敗は188件、未対応は148件でした。

## 制限

- シーケンサーは受け付けるが、シーケンスの要求の型には合わない型の item は、シーケンスの `send_request` で fatal として報告されるようになります。
- `item_done` を呼ぶ前に要求のトランザクション番号を変えるドライバーは、その要求の待ちを終わらせなくなります。

## 再現方法

検証プログラムの手順は [START-ITEM-ERROR](start-item-error.ja.md#再現方法) にあります。

ビルドは [START-ITEM-ERROR](start-item-error.ja.md#再現方法) の手順で作ります。
全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/l51fix.json` は [PHASE-WAIT](phase-wait.ja.md#再現方法) の 0001 から 0051 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-q58$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/q58$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-q58compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-q58compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-q58compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/q58compat.json"
expect=()
for id in $(awk -F, '($1 == "CORE" && $2 ~ /^L(031|082|085|090)$/) ||
    ($1 == "SEQ" && $2 ~ /^L(012|016|018)$/) {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/l51fix.json" "$SUITE/out/q58fix.json"
```
