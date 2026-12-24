# M3 CORE OBJECTION-TOTALS — 伝播モード0での中間のオブジェクトの合計

[English](objection-totals.md) · [パッチ 0052](../patches/0052-objection-skipped-totals.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.5.1.3.2 によれば、伝播モードが0のときは、ソースとトップのあいだのコールバックはすべて飛ばされます。10.5.1.5.4 によれば、`get_objection_total` は、そのオブジェクトとすべての子孫が上げた objection の数を返します。
UVM 2020.3.2 はモード0のとき、ソースの raise と drop をそのままトップへ渡すので、あいだのオブジェクトの合計は0のままです（グループ L082）。

修正モードでは、[0052](../patches/0052-objection-skipped-totals.patch) により、そうした raise と drop のたびに、ソースとトップのあいだのオブジェクトの合計も変わります。そのフックは呼びません。
これにより、あいだのオブジェクトの `get_objection_total` と `wait_for_total_count` は、モード1と同じく子孫の objection を数えます。
モード1は変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_OBJECTION_TOTALS` を定義すると期待値と一致しました。
objection を使うスイートのほかの364件は、0001 から 0052 までのビルドでどちらのモードでも同じ結果でした。ただし、0048、0049、0051 が変える5件は除きます。

[`objection_totals_controls.sv`](objection_totals_controls.sv) は、test、a、b、c の階層を作り、モード0とモード1の objection を1つずつ作ります。
c で2つ、続いて b で1つ上げ、c の分と b の分を下ろし、そのたびに c、b、a、test、ルートの合計を出します。
続いて同じ objection をもう一度上げ、b の分を先に、c の分を後に下ろします。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | モード0、公式版 | モード0、修正モード | モード1、両方 |
|---|---|---|---|
| c で2つ上げる | 2/0/0/0/2 | 2/2/2/2/2 | 2/2/2/2/2 |
| b で1つ上げる | 2/1/0/0/3 | 2/3/3/3/3 | 2/3/3/3/3 |
| c の2つを下ろす | 0/1/0/0/1 | 0/1/1/1/1 | 0/1/1/1/1 |
| b の1つを下ろす | 0/0/0/0/0 | 同じ | 同じ |
| もう一度上げ、b の1つを先に下ろす | 2/0/0/0/2 | 2/2/2/2/2 | 2/2/2/2/2 |
| 続いて c の2つを下ろす | 0/0/0/0/0 | 同じ | 同じ |

どちらのビルドでも、一度もソースにならない a が受けたフックは、モード0で0回、モード1で4回でした。
モード0で a の合計が3になるのを待つ処理は、公式版では戻らず、修正モードでは b で上げた後に戻りました。
b が c より先に下ろしたとき、モード1では、どちらのビルドでも b の `all_dropped` が1回動きました。
モード0では、公式版では b が自分の objection を下ろしたときに1回動き、修正モードでは動きませんでした。

互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を3つ試し、どれも捉えました。新しい合計の更新をなくすと公式版の行に戻り、drop を無視すると b、a、test の合計が下がらず、ソースの親だけを変えると a と test の合計が誤ったままでした。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0058 までの全件比較の結果は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) にあります。

## 制限

- モード0で、子孫がまだ持っているうちに自分の objection をすべて下ろしたオブジェクトは、その時点では合計が0にならないので、その drop ではドレインも `all_dropped` も起きません。
  合計が0になるのは子孫の drop が通るときで、それは中間のコールバックなのでモード0では飛ばされます。
  モード0でこうしたオブジェクトの `all_dropped` を待つコードは、それを受け取らなくなります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m52$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-m52compat 2020.3.2-m52fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=objection_totals_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/objection_totals_controls.sv | grep '^UT:'
done
```

0001 から 0058 までの全件比較の手順は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) にあります。
