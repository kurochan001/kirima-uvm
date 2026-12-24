# M3 RAL BACKDOOR-INHERIT — 保存しない継承したバックドア

[English](backdoor-inherit.md) · [パッチ 0084](../patches/0084-backdoor-inherit.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.4.6.1 と 18.6.7.1 によれば、レジスターとメモリーの `get_backdoor` は自分のユーザー定義のバックドアを返し、それがなく `inherited` が真なら、親のブロックのバックドアを返します。
UVM 2020.3.2 は、ブロックで見つけたバックドアを、レジスターやメモリーに設定されたものとして保存します。
そのため、後の `get_backdoor(0)` がそれを返し、ブロックでの後の変更も見えません（グループ L120）。

修正モードでは、[0084](../patches/0084-backdoor-inherit.patch) により、どちらのメソッドも、`uvm_reg_block::get_backdoor` と同じく、継承したバックドアを保存せずに返します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_BACKDOOR_INHERIT` を定義すると期待値と一致しました。

[`ral_backdoor_controls.sv`](ral_backdoor_controls.sv) は、子のブロックにあるレジスターとメモリーが返すバックドアの名前を出します。
どのビルドでも、レジスターとメモリーは同じ名前を返しました。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版：継承を含む、自分だけ | 修正モード：継承を含む、自分だけ |
|---|---|---|
| 親のブロックに `outer` がある | `outer`、`outer` | `outer`、なし |
| 続いて子のブロックが `inner` を設定する | `outer`、`outer` | `inner`、なし |
| レジスターとメモリーが `own` を設定する | `own`、`own` | `own`、`own` |

互換モードのビルドが、元に戻した変更の役を果たします。
継承したバックドアを返さない変異では、2行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0088 までの全件の結果は [PREDICTOR-TARGET](predictor-target.ja.md#全件比較) にあります。

## 制限

- レジスターの `set_backdoor` は、前のバックドアの更新スレッドが動いていると警告します。修正モードでは、継承したバックドアがそこで見つかることはなくなります。

## 再現方法

ビルドは [PREDICTOR-TARGET](predictor-target.ja.md#再現方法) のとおりに用意します。`ral_backdoor_controls.sv` の手順もそこにあります。
