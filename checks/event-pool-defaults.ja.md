# M3 CORE EVENT-POOL-DEFAULTS — どのイベントプールにもあるイベント

[English](event-pool-defaults.md) · [パッチ 0117](../patches/0117-event-pool-defaults.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.4.1 によれば、イベントプールには、既定で `begin`、`accept`、`end` のイベントがあります。
UVM 2020.3.2 では、新しいプールは空で、トランザクションのプールには `begin` と `end` があり、`accept` がありません（グループ L079）。

修正モードでは、[0117](../patches/0117-event-pool-defaults.patch) により、イベントプールの中身を初めて調べたときに、足りないイベントを加えます。
調べるとは、`exists`、`num`、`first`、`last`、`next`、`prev`、`delete`、`print` とコピーのことです。
`get` はこれまでどおり、返すイベントだけを作ります。
そのため、プールを調べないトランザクションには余分なイベントができず、そのようなテストの乱数も変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_EVENT_POOL_DEFAULTS` を定義すると期待値と一致しました。

[`event_pool_controls.sv`](event_pool_controls.sv) では、プールをいくつかの方法で調べます。
公式版と互換モードのビルドは同じ行を出しました。

| 場面 | 公式版 | 修正モード |
|---|---|---|
| 新しいプールで3つの名前の `exists`、`num` | 0、0 | 1、3 |
| 前向きと後ろ向きのキー | なし | 3つの名前 |
| 先に利用者が `accept` を追加 | そのイベントだけ | そのイベントと `begin`、`end` |
| その後 `accept` を削除 | プールにない | プールにない |
| 調べていないプールのコピー | 空 | 元と同じ3つのイベント |
| トランザクションのプール | `begin`、`end` | 3つの名前 |
| 全体のイベントプール | 空 | 3つの名前 |
| バリアのプール、整数のプール | 利用者が加えたもの | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異は6つとも出力を変え、変わったのは14行のうち1行から10行でした。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。
プールやトランザクションのイベントを使い、これまで一致していたスイートの84件は、すべて一致したままです。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0117 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) の 0001 から 0110 までの修正モードのビルドと比べると、0001 から 0117 までの修正モードのビルドで変わったのは15件だけで、15件とも一致するようになりました。
[FRONTDOOR-CLEAR](frontdoor-clear.ja.md) の4件、[PACKER-CAPACITY](packer-capacity.ja.md) の3件、[ROOT-SEQUENCE](root-sequence.ja.md)、[PHASE-SCHEDULE-FIND](phase-schedule-find.ja.md)、[LOCK-ORDER](lock-order.ja.md) の2件ずつ、[NONE-VERBOSITY](none-verbosity.ja.md) と EVENT-POOL-DEFAULTS の1件ずつです。
一致は2,620件、失敗は61件、未対応は148件でした。

## 制限

- プールのイベントを数えるコードや、すべてをたどるコードには、この3つのイベントも見えます。
- `uvm_event_pool` は、10.4.1.1 が宣言するクラスではなく、`uvm_object_string_pool` の特殊化のままです。ほかのコードがこの型に頼っているためです。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)のとおりに用意し、`KIRIMASIM` に絶対パスを設定して、リポジトリーの直下から始めます。
このビルドは、[NONE-VERBOSITY](none-verbosity.ja.md) から EVENT-POOL-DEFAULTS までのページで使います。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n117$mode" \
    patches/000[1-9]-*.patch patches/00[1-9][0-9]-*.patch patches/010[0-9]-*.patch \
    patches/011[0-7]-*.patch
done
for top in base_limit_controls frontdoor_clear_controls \
  phase_schedule_controls lock_order_controls event_pool_controls; do
  for lib in 2020.3.2 2020.3.2-n117compat 2020.3.2-n117fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

全件の比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` に[準備](../docs/failures.ja.md#再現方法)と[C0 の検査](compat.ja.md#再現方法)の公式版の結果と出力を、`$SUITE/out/k110fix.json` に [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) の 0001 から 0110 までの修正モードの結果を置きます。
失敗が残るので、実行の終了コードは1です。
比較の終了コードは0になります。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-n117$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/n117$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-n117compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-n117compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-n117compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/n117compat.json"
expect=()
for id in $(awk -F, '$1 $2 ~ /^(PACK(I036|I038|I039)|READ(I002|I004|I014|I046)|SEQL042|COREL079)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/k110fix.json" "$SUITE/out/n117fix.json"
```
