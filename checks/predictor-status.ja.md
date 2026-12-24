# M3 READ PREDICTOR-STATUS — 幅の広いレジスターで失敗したワード

[English](predictor-status.md) · [パッチ 0106](../patches/0106-predictor-status.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 19.3.2.1 によれば、`uvm_reg_predictor` は観測したデータでミラー値を更新します。
17.2.2.1 によれば、`UVM_IS_OK` 以外の状態は、操作の失敗を表します。
バスのワードが複数要るレジスターでは、UVM 2020.3.2 は最初のワードの状態だけを使います。
後のワードが失敗しても、予測器はそのデータでミラー値を更新し、`UVM_IS_OK` を送ります（グループ I035）。

修正モードでは、[0106](../patches/0106-predictor-status.patch) により、`UVM_IS_OK` でない最初の状態を操作全体の状態にします。
このときミラー値は変わりません。最初のワードが失敗したときは、以前からこの動作です。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PREDICTOR_STATUS` を定義すると期待値と一致しました。

[`read_reg_controls.sv`](read_reg_controls.sv) では、24ビットのレジスターに8ビットのワードを3つ送ります。
状態は `UVM_IS_OK`、`UVM_NOT_OK`、`UVM_HAS_X` の組み合わせのうち、少なくとも1つが `UVM_IS_OK` の19通りです。
公式版と互換モードのビルドは同じ行を出しました。

| ワード | 公式版：ミラー値、送られた状態 | 修正モード |
|---|---|---|
| すべて `UVM_IS_OK` | 更新、`UVM_IS_OK` | 同じ |
| 最初のワードが失敗（10通り） | 元のまま、最初のワードの状態 | 同じ |
| 最初は `UVM_IS_OK` で、後のワードが失敗（8通り） | 更新、`UVM_IS_OK` | 元のまま、最初の失敗の状態 |

互換モードのビルドが、元に戻した変更の役を果たします。
最後のワードの状態を使う変異では12行が、`UVM_NOT_OK` だけを見る変異では6行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0110 までの全件の結果は [PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) にあります。

## 再現方法

ビルドは [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) のとおりに用意します。`read_reg_controls.sv` の手順もそこにあります。
