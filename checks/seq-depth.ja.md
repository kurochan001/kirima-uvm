# M3 SEQ SEQ-DEPTH — sequence item の計算した深さ

[English](seq-depth.md) · [パッチ 0065](../patches/0065-sequence-item-depth.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.1.2.9 によれば、`get_depth` は最後の `set_depth` の値を返し、`set_depth` を一度も呼んでいなければ、item の上にある親の数に1を足した値を返します。
UVM 2020.3.2 は計算した深さを `set_depth` と同じ変数にしまい、以後その値を返すので、後で `set_parent_sequence` を呼んでも深さが変わりません（グループ L092）。

修正モードでは、[0065](../patches/0065-sequence-item-depth.patch) により、`get_depth` がしまった値を返すのは `set_depth` を呼んだ後だけです。
それ以外は、呼ぶたびに今の親から、今までどおり親の深さに1を足して計算します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_SEQ_DEPTH` を定義すると期待値と一致しました。

[`seq_item_state_controls.sv`](seq_item_state_controls.sv) は、シーケンス c の親を変えながら深さを出します。公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| c の上に親 b と a | 3 | 3 |
| c の親を a にする | 3 | 2 |
| c に親がない | 3 | 1 |
| `set_depth(7)` の後に親を b にする | 7 | 7 |
| b で `set_item_context` を呼んだ item の親を a にする | 3 | 3 |

互換モードのビルドが、元に戻した変更の役を果たします。
`set_depth` を呼んだことを記録しない変異を試し、捉えました。`set_depth(7)` の後の深さが3に、item の深さが2になりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- `start_item` と `start` が呼ぶ `set_item_context` は `set_depth` で深さを設定するので、最後の行のとおり、その後に親を変えても深さは変わりません。
- `set_depth` で深さを設定した親は、公式版と同じく、その深さを子に足します。14.1.2.9 は親の数だけを数えます。

## 再現方法

ビルドは [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) のとおりに用意します。`seq_item_state_controls.sv` の手順もそこにあります。
