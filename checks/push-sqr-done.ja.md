# M3 SEQ PUSH-SQR-DONE — push sequencer の要求の FIFO

[English](push-sqr-done.md) · [パッチ 0063](../patches/0063-push-sequencer-item-done.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 15.6.3.3 によれば、`uvm_push_sequencer` の `run_phase` は、調停し、選んだシーケンスに要求を送らせ、item を `req_port` に `put` し、`put` が戻ったら item の待ちを終わらせる、という手順を繰り返します。
UVM 2020.3.2 は要求の FIFO を peek して item を選び、取り出しません。
次の `send_request` は FIFO がいっぱいなので fatal の `SQRSNDREQGNI` を報告し、ループは最初の item をまた `put` します（グループ L019）。

修正モードでは、[0063](../patches/0063-push-sequencer-item-done.patch) により、pull sequencer の `item_done` と同じく、`put` が戻ったときに item を FIFO から取り出します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PUSH_SQR_DONE` を定義すると期待値と一致しました。

[`sequencer_flow_controls.sv`](sequencer_flow_controls.sv) では、実行が続くよう、エラーと fatal のメッセージをすべてレポートキャッチャーが記録して捕まえます。
シーケンスが値1、2、3の item を push sequencer から push driver へ送ります。公式版と互換モードのビルドは同じ行を出しました。

| 観察 | 公式版 | 修正モード |
|---|---|---|
| ドライバーが受け取った値 | 1、1、1 | 1、2、3 |
| 報告 | fatal `SQRSNDREQGNI` を2回 | なし |
| シーケンスが終えた item | 3 | 3 |

互換モードのビルドが、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- 分かっている制限はありません。公式版の push sequencer は、fatal なしに2つ目の item を送れません。

## 再現方法

ビルドは [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) のとおりに用意します。`sequencer_flow_controls.sv` の手順もそこにあります。
