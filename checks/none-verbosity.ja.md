# M3 READ NONE-VERBOSITY — 止められないレポート

[English](none-verbosity.md) · [パッチ 0111](../patches/0111-none-verbosity.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 F.2.2.4 によれば、冗長度が `UVM_NONE` のレポートは常に出力され、冗長度の設定では止められません。
UVM 2020.3.2 の `uvm_report` は、有効な冗長度が負のとき、このような情報メッセージを捨てます（グループ I046）。

修正モードでは、[0111](../patches/0111-none-verbosity.patch) により、このメッセージも出ます。
`uvm_report_enabled` は、6.3.3.2 のとおり、2つの数を比べるだけです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_NONE_VERBOSITY` を定義すると期待値と一致しました。

[`base_limit_controls.sv`](base_limit_controls.sv) では、レベルが -100、-1、0、100 のレポートオブジェクトに、冗長度が -1、0、1、200 の情報メッセージを送ります。
公式版と互換モードのビルドは同じ行を出しました。
修正モードで変わったのは20行のうち2行です。
レベルが -100 と -1 のとき、捨てられていた `UVM_NONE` のメッセージが出るようになりました。
このとき `uvm_report_enabled` は、どのビルドでも0を返しました。

互換モードのビルドが、元に戻した変更の役を果たします。
`UVM_LOW` までのすべての冗長度を通す変異では4行が、負の冗長度も通す変異では1行が変わりました。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ34行を出しました。

0001 から 0117 までの全件の結果は [EVENT-POOL-DEFAULTS](event-pool-defaults.ja.md#全件比較) にあります。

## 制限

- `` `uvm_info `` は、B.1.1.1 のとおり、先に `uvm_report_enabled` を呼びます。そのため、レベルが負なら `UVM_NONE` のメッセージも捨てます。
- シーケンスアイテムの `uvm_report` は変わりません。規格が、`uvm_report_enabled` が0を返せば何もせずに戻ると定めているためです（[ITEM-REPORT-FILTER](item-report-filter.ja.md)）。

## 再現方法

ビルドは [EVENT-POOL-DEFAULTS](event-pool-defaults.ja.md#再現方法) のとおりに用意します。`base_limit_controls.sv` の手順もそこにあります。
