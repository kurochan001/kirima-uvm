# M3 CORE STREAM-WARN — 初期化していないストリームの警告

[English](stream-warn.md) · [パッチ 0038](../patches/0038-stream-uninitialized-warning.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 7.2.3.1 から 7.2.3.3 によれば、`uvm_tr_stream::get_db`、`get_scope`、`get_stream_type_name` は、`do_open` でストリームを初期化する前に呼ばれると警告を出します。
UVM 2020.3.2 は、フラグが立っている間だけ警告します。フラグは0で始まり、`free` でだけ立ち、1回警告すると下ります。
そのため、一度も開いていないストリームは警告を出さず、解放したストリームは1回だけ出します（グループ L074）。

修正モードでは、[0038](../patches/0038-stream-uninitialized-warning.patch) により、ストリームが初期化されていない間はこれらを呼ぶたびに `UVM/REC_STR/NO_CFG` を警告として出します。
警告のマクロがある行は変えていません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_STREAM_WARN` を定義すると期待値と一致しました。
ストリーム、データベース、レコーダー、`begin_tr` を使うスイートのほかの117件は、修正モードの [TR-STATE](tr-state.ja.md) の6件を除き、0001 から 0038 までのビルドでどちらのモードでも同じ結果でした。

[`stream_warn_controls.sv`](stream_warn_controls.sv) は、一度も開いていないストリーム、データベースが開いたストリーム、そのストリームを `free` した後に問い合わせます。
各問い合わせでは3つのメソッドを2回ずつ呼び、キャッチャーが `UVM/REC_STR/NO_CFG` の警告を数えます。公式版と互換モードのビルドは同じ行を出しました。

| ストリーム | 公式版 | 修正モード |
|---|---|---|
| 一度も開いていない | 警告0件 | 警告6件 |
| 開いた | 警告0件、データベース、スコープ、型を返す | 同じ |
| 解放した | 警告1件 | 警告6件 |

返る値はどのビルドでも同じでした。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0038 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[HEARTBEAT](heartbeat.ja.md#全件比較) の 0001 から 0033 までの修正モードのビルドと比べると、0001 から 0038 までの修正モードのビルドで変わったのは14件だけで、14件とも一致するようになりました。
[TIME-NAME](time-name.ja.md) の2件、[REPORT-VERBOSITY](report-verbosity.ja.md) の1件、[TR-STATE](tr-state.ja.md) の6件、[FACTORY-NAME](factory-name.ja.md) の4件、STREAM-WARN の1件です。
一致は2,457件、失敗は224件、未対応は148件でした。

## 制限

- 初期化していないストリームや解放したストリームを何度も問い合わせるコードは、修正モードでは呼び出しごとに警告を受け取ります。
- `uvm_recorder::get_stream` は引き続き1回だけ警告します。16.4.3 も同じ書き方ですが、これで失敗するスイートのテストはありません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "w38$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-w38compat 2020.3.2-w38fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=stream_warn_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/stream_warn_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/r33fix.json` は [HEARTBEAT](heartbeat.ja.md#再現方法) の 0001 から 0033 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "w38$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-8]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-w38$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/w38$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-w38compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-w38compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-w38compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/w38compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(028|029|030|033|034|069|074|086|159)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/r33fix.json" "$SUITE/out/w38fix.json"
```
