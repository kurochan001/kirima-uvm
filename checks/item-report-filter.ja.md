# M3 SEQ ITEM-REPORT-FILTER — 有効でない sequence item の報告

[English](item-report-filter.md) · [パッチ 0066](../patches/0066-sequence-item-report-filter.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.1.3.3 によれば、`uvm_sequence_item` の報告のメソッドは、`uvm_report_enabled` が0を返すと何もせずに戻ります。
14.1.3.2 によれば、メッセージの冗長度が設定した冗長度より大きいとき、`uvm_report_enabled` は0を返します。
UVM 2020.3.2 は `UVM_INFO` についてしか `uvm_report_enabled` を確かめないので、item のシーケンサーの冗長度の上限を超える警告、エラー、fatal も `uvm_process_report_message` に届きます（グループ L091）。

修正モードでは、[0066](../patches/0066-sequence-item-report-filter.patch) により、`uvm_report` は `report_enabled_checked` が1でない限り、どの重大度でも `uvm_report_enabled` を確かめます。
報告のマクロは先に確かめて1を渡すので、変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ITEM_REPORT_FILTER` を定義すると期待値と一致しました。

[SEQ-DEPTH](seq-depth.ja.md) で説明した [`seq_item_state_controls.sv`](seq_item_state_controls.sv) では、item のシーケンサーの冗長度の上限を `UVM_NONE` にし、レポートハンドラーに届いたメッセージをレポートキャッチャーで数えます。
公式版と互換モードのビルドは同じ行を出しました。

| item の呼び出し | 公式版 | 修正モード |
|---|---|---|
| 4つの重大度の `uvm_report_*` を `UVM_HIGH` で | 警告、エラー、fatal | なし |
| 同じものを `UVM_NONE` で | 4つとも | 同じ |
| 警告とエラーを `UVM_HIGH`、`report_enabled_checked` 1 で | 両方 | 同じ |
| `UVM_NO_ACTION` の ID の警告とエラー | 両方 | 同じ |
| `` `uvm_warning_context `` と `` `uvm_error_context `` | 両方 | 同じ |

14.1.3.2 のとおり、sequence item の `uvm_report_enabled` は冗長度だけを比べるので、どちらのビルドでも `UVM_NO_ACTION` はメッセージを止めません。
変更は1つの条件で、互換モードのビルドは公式版の条件をコンパイルするので、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- `uvm_report_object` は、情報だけを絞る公式版の検査のままです。グループのテストは `uvm_sequence_item` だけを扱います。
- 上限を超える冗長度で直接呼んだ警告、エラー、fatal は、レポートサーバーに数えられなくなります。

## 再現方法

ビルドは [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) のとおりに用意します。`seq_item_state_controls.sv` の手順もそこにあります。
