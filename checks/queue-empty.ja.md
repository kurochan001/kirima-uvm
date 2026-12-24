# M3 CORE QUEUE-EMPTY — 空の uvm_queue からの取り出し

[English](queue-empty.md) · [パッチ 0029](../patches/0029-queue-pop-empty-warning.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 11.3.2.8 と 11.3.2.9 によれば、空の `uvm_queue` の `pop_front` と `pop_back` は警告を出し、IEEE 1800 の表7-1が定める、存在しない配列要素の値を型 `T` で返します。
UVM 2020.3.2 は SystemVerilog のキューを確かめずに取り出します。UVM は何も報告せず、メッセージが出るとしてもシミュレーターからで、レポートハンドラーやキャッチャーには届きません（グループ L036 と L083、3件）。

修正モードでは、[0029](../patches/0029-queue-pop-empty-warning.patch) が、キューが空のとき、`get` の `QUEUEGET` の警告と同じように両方のメソッドで `QUEUEPOP` を警告として出し、代入していない型 `T` の変数を返します。この変数はその値を持っています。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは警告がキャッチャーに届かないので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_QUEUE_EMPTY` を定義すると、期待値と一致しました。
`uvm_queue` を使うスイートのほかの11件は、0001 から 0029 までのビルドでどちらのモードでも同じ結果でした。

[`queue_empty_controls.sv`](queue_empty_controls.sv) は、4値、2値、文字列、列挙、クラスの型の空のキュー、一度入れてから空にしたキュー、最後に2つの要素があるキューから取り出します。キャッチャーが `QUEUEPOP` の警告を数えます。
公式版では修正を再現できないので、対照に定義はありません。公式版と互換モードのビルドは同じ行を出し、数えた警告は0件でした。kirimasim は `uvm_queue.svh` の2つの取り出しでそれぞれ1回ずつ独自の警告を出しましたが、キャッチャーには届きません。
修正モードのビルドは同じ値を返し、空のキューからの7回の取り出しでそれぞれ1件の警告を数え、メソッド名を示す行を出しました。要素の取り出しでは警告を数えませんでした。

2種類の変異はどちらも出力を変えました。警告を省くと公式版の件数になり、要素が1つ残っているときに警告すると、その要素ではなく既定の値を返しました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ件数の警告を数えました。2値のシミュレーターなので、どちらのビルドでも空の4値と列挙のキューで x ではなく0を返しました。

0001 から 0033 までの全件比較の結果は [HEARTBEAT](heartbeat.ja.md#全件比較) にあります。

## 制限

- 既定の値が返るまで `uvm_queue` から取り出し続けるコードでは、修正モードで最後の取り出しに警告が1件出ます。先に `size()` を確かめれば出ません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n29$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch
done
for lib in 2020.3.2 2020.3.2-n29compat 2020.3.2-n29fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=queue_empty_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/queue_empty_controls.sv | grep '^UT:'
done
```

0001 から 0033 までの全件比較の手順は [HEARTBEAT](heartbeat.ja.md#再現方法) にあります。
