# M3 CORE HEARTBEAT — ハートビートの再開と数えるコンポーネント

[English](heartbeat.md) · [パッチ 0033](../patches/0033-heartbeat-restart-tracked.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.6.2.6 によれば、`uvm_heartbeat::start` に null のイベントを渡すと、前に設定したイベントを使います。エラーになるのは、モニターが動いていて、イベントが今のイベントと異なるときだけです。
UVM 2020.3.2 は、モニターが動いている間は null も異なるイベントとして扱い、そのエラーメッセージが null のイベントの `get_name` を呼ぶので、null アクセスでシミュレーションが止まります（グループ L080）。

F.2.11 によれば、ハートビートのモードは追跡するコンポーネントを数えます。ウィンドウの中で、すべて、ちょうど1つ、またはいずれかが異議を出すか取り下げる必要があります。
UVM 2020.3.2 は、コンテキストに届く異議の発生元をすべて数えます。そのため、追跡していないコンポーネントがあると `UVM_ONE_ACTIVE` は2つ以上のコンポーネントを見ます（グループ L064）。そのコンポーネントは、`UVM_ALL_ACTIVE` が以後のウィンドウごとに調べる表にも残ります。

修正モードでは、[0033](../patches/0033-heartbeat-restart-tracked.patch) により、`ILHBVNT` は null でないイベントのときだけ出します。コールバックは、`set_heartbeat` か `add` で登録したコンポーネントだけを数えます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_HEARTBEAT` を定義すると期待値と一致しました。
`uvm_heartbeat` を使うスイートのほかの15件は、0001 から 0033 までのビルドでどちらのモードでも同じ結果でした。
そのうち `set_mode(UVM_NO_HB_MODE)` でハートビートを止める2件は引き続き失敗し、READ のグループ I013 の判断を待っています。

[`heartbeat_controls.sv`](heartbeat_controls.sv) は、`stop` の後と動いている間に、null のイベントでハートビートを再開します。
次に `UVM_ONE_ACTIVE` で `actor_a` と `actor_b` を追跡し、ウィンドウごとに `actor_a` と追跡していない `outsider` が異議を出して取り下げます。
最後に `UVM_ALL_ACTIVE` に切り替え、追跡する2つがどちらも出して取り下げます。レポートキャッチャーが `HBFAIL` と `ILHBVNT` を数えます。

公式版と互換モードのビルドは同じ行を出しました。動いている間の再開で null アクセスにより止まりました。その再開を省く `SKIP_RUNNING_RESTART` を定義すると、最後まで動きました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| `stop` の後の再開 | エラー0件 | エラー0件 |
| 動いている間の再開 | null アクセス | エラー0件 |
| `UVM_ONE_ACTIVE` の2つのウィンドウ | `HBFAIL` 2件 | 0件 |
| `UVM_ALL_ACTIVE` の2つのウィンドウ | `HBFAIL` さらに2件 | 0件 |

公式版では `outsider` が表に残るので、追跡する2つがどちらも動いていても `UVM_ALL_ACTIVE` はウィンドウごとに失敗しました。
どのビルドも、関係のない `NO_VISIT_CHECK` の警告を同じように出しました。
すべての発生元を数える変異では `HBFAIL` の数が公式版と同じになり、null を異なるイベントとして扱う変異では null アクセスで止まりました。

Verilator 5.054 も、`SKIP_RUNNING_RESTART` を定義した公式版と、定義しない修正モードのビルドで、kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0033 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[LINK-FREED](link-freed.ja.md#全件比較) の 0001 から 0028 までの修正モードのビルドと比べると、0001 から 0033 までの修正モードのビルドで変わったのは14件だけでした。
13件は一致するようになりました。[QUEUE-EMPTY](queue-empty.ja.md) の3件、[FIELD-OP](field-op.ja.md) の4件、[REPORT-RESET](report-reset.ja.md) の2件、[OBJECTORS](objectors.ja.md) の1件、HEARTBEAT の3件です。
残る1件は REPORT-RESET のテストで、期待どおりの行を出しますが、期待するエラーをスイートが宣言していないので失敗になりました。
一致は2,443件、失敗は238件、未対応は148件でした。

## 制限

- 修正モードでは、追跡していないコンポーネントが異議を出しても、`UVM_ANY_ACTIVE` と `UVM_ONE_ACTIVE` の条件を満たしません。
- `set_mode(UVM_NO_HB_MODE)` は引き続きモードを読むだけです。引数の既定値が `UVM_NO_HB_MODE` なので、それを渡すとハートビートを止めるかどうかは READ の判断 I013 に含まれます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r33$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-3]-*.patch
done
for lib in 2020.3.2 2020.3.2-r33compat 2020.3.2-r33fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  for define in -DSKIP_RUNNING_RESTART -DALL_STEPS; do
    "$KIRIMASIM" --timescale=1ns/1ps --top=heartbeat_controls "+incdir+$src" -DUVM_NO_DPI \
      "$define" "$src/uvm_pkg.sv" checks/heartbeat_controls.sv | grep '^UT:'
  done
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/m28fix.json` は [LINK-FREED](link-freed.ja.md#再現方法) の 0001 から 0028 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r33$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-3]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-r33$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/r33$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-r33compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-r33compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-r33compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/r33compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(025|026|036|064|072|080|081|083)$/ {print $3}' docs/failures.csv) \
    u06/test_reporting_shared_reset_restores_all_threshold_keys_before_live_filtering; do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  --expect-reason u06/test_report_handler_reset_clears_pair_severity_override \
  "$SUITE/out/m28fix.json" "$SUITE/out/r33fix.json"
```
