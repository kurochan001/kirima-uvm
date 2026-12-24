# M3 SEQ FINISH-ITEM-CHECK — finish_item の引数の検査

[English](finish-item-check.md) · [パッチ 0057](../patches/0057-finish-item-argument-checks.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.2.6.3 によれば、`finish_item` は、item が null のとき、シーケンスのとき、item のシーケンサーが null のときに、エラーメッセージを出してすぐ戻ります。
UVM 2020.3.2 は item を調べないので、null の item ではシミュレーションが null の参照で止まります。
シーケンサーがないときは fatal を報告したうえで `mid_do` と null のシーケンサーを呼ぶので、やはり null の参照で止まります（グループ L016）。

修正モードでは、[0057](../patches/0057-finish-item-argument-checks.patch) により、`finish_item` はまず null の item とシーケンスを、`start_item` と同じ ID の `UVM_ERROR` で報告して戻ります。
シーケンサーがないときは、公式版の ID と文の `UVM_ERROR` で報告し、`mid_do` の前に戻ります。
検査を通る item は変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FINISH_ITEM_CHECK` を定義すると期待値と一致しました。

[START-ITEM-ERROR](start-item-error.ja.md) で説明した [`seq_item_controls.sv`](seq_item_controls.sv) は、公式版が止まる場面を1つずつ別に走らせます。
公式版と互換モードのビルドは同じ行を出しました。

| 場面 | 公式版 | 修正モード |
|---|---|---|
| `+FINISH_NULL`：null の item で `finish_item` | `finish_item` の中で null の参照で止まる | error `NULLITM`、`mid_do` なし |
| `+FINISH_SEQ`：シーケンスで `finish_item` | `finish_item` の中で null の参照で止まる | error `SEQNOTITM`、`mid_do` なし |
| `+LONE`：シーケンサーのない item で `finish_item` | fatal `STRITM`、その後 null の参照で止まる | error `STRITM`、`mid_do` なし |

互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を3つ試し、どれも捉えました。null の検査をなくすと null の item で再び null の参照で止まり、シーケンスの検査をなくすとシーケンスが `STRITM` として報告され、`STRITM` の後の return をなくすと item が null の参照まで進みました。
Verilator 5.054 も、4つの場面のすべてで公式版と修正モードのビルドについて kirimasim と同じ行を出し、公式版を同じ null の参照で止めました。

0001 から 0058 までの全件比較の結果は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) にあります。

## 制限

- 新しい2つのメッセージは `start_item` の ID `NULLITM` と `SEQNOTITM` を使うので、これらの ID のレポートの絞り込みは `finish_item` にも効きます。

## 再現方法

手順は [START-ITEM-ERROR](start-item-error.ja.md#再現方法) にあります。
0001 から 0058 までの全件比較の手順は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) にあります。
