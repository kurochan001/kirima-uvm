# M3 SEQ RESPONSE-REPORT-DEFAULT — 応答キューのエラー報告の既定値

[English](response-report-default.md) · [パッチ 0060](../patches/0060-response-report-default.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.2.7.4 と 14.2.7.5 によれば、シーケンスは応答キューがあふれたとき、既定でエラーを報告します。
UVM 2020.3.2 では報告を有効にするビットが0で始まるので、`set_response_queue_error_report_enabled(1)` を呼ぶまで、あふれた応答は報告なしに捨てられます（グループ L040）。

修正モードでは、[0060](../patches/0060-response-report-default.patch) により、このビットが1で始まります。
`set_response_queue_error_report_enabled(0)` を呼ぶシーケンスは公式版と同じ動作のままです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_RESPONSE_REPORT_DEFAULT` を定義すると期待値と一致しました。

[`response_queue_controls.sv`](response_queue_controls.sv) は、始めていないシーケンスに `put_response` で応答を渡し、各手順の後に報告の設定、深さ、エラー、キューの応答の数を出します。
エラーはレポートキャッチャーで数えます。公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 新しいシーケンス | 報告0、深さ8 | 報告1、深さ8 |
| 深さ1で応答を2つ | エラーなし、1つ残る | エラー1、1つ残る |
| `set_response_queue_error_report_enabled(0)` の後に同じこと | エラーなし、1つ残る | 同じ |

変更は1つのビットの初期値で、互換モードのビルドは公式版の値をコンパイルするので、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- 応答を読まずに応答キューをあふれさせるシーケンスを持つテストは、捨てた応答ごとにエラーを1つ報告するようになります。

## 再現方法

手順は [RESPONSE-DEPTH-CHECK](response-depth-check.ja.md#再現方法) にあります。
