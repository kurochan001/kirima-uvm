# M3 TEXT PRINTED-NAMES — 規格に印刷された2つの名前

[English](printed-names.md) · [パッチ 0102](../patches/0102-printed-names.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 D.4.3 はレポートのコールバックの型を `uvm_report_db` として、15.3.2.23 は `uvm_sequencer_base` のメソッドを `is_auto_enabled_recording_enabled` として宣言しています。
UVM 2020.3.2 にあるのは、`uvm_report_cb` と、15.2.1.2.11 が使う名前の `is_auto_item_recording_enabled` だけです。
そのため、印刷された名前を使うコードはコンパイルできません（グループ I042、I023）。

修正モードでは、[0102](../patches/0102-printed-names.patch) により、公式版の名前に加えて印刷された名前も使えます。
型は `uvm_report_cb` と同じ型で、メソッドは `is_auto_item_recording_enabled` の結果を返します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PRINTED_NAMES` を定義すると期待値と一致しました。

[`printed_names_controls.sv`](printed_names_controls.sv) は、両方の名前を使います。
公式版と互換モードのビルドはこのファイルを拒否しました。
修正モードのビルドでは、2つのメソッドがどちらも最初は1、`disable_auto_item_recording` の後は0を返しました。
`uvm_report_db` で加えたコールバックはメッセージを捕まえ、`uvm_report_cb::delete` で外すと捕まえなくなりました。

互換モードのビルドが、元に戻した変更の役を果たします。
新しいメソッドが常に1を返す変異では、1行が変わりました。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ3行を出しました。

0001 から 0110 までの全件の結果は [PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) にあります。

## 制限

- ライブラリー自身が呼ぶのは `is_auto_item_recording_enabled` だけです。シーケンサーが何を記録するかを変えるには、こちらをオーバーライドします。新しいメソッドも同じ結果を返します。

## 再現方法

ビルドは [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) のとおりに用意します。`printed_names_controls.sv` の手順もそこにあります。
