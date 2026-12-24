# M3 RAL VREG-FIELD-POST-ORDER — 仮想フィールドの post のメソッド

[English](vreg-field-post-order.md) · [パッチ 0087](../patches/0087-vreg-field-post-order.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.10.5.2 と 18.10.5.4 によれば、登録したコールバックメソッドは、仮想フィールドの `post_write` と `post_read` のメソッドより先に呼ばれます。
仮想フィールドを単独でアクセスすると、UVM 2020.3.2 はメソッドを先に呼びます（グループ L133）。
仮想レジスターを通すアクセスは、もともと規格のとおりです。

修正モードでは、[0087](../patches/0087-vreg-field-post-order.patch) により、`uvm_vreg_field::write` と `uvm_vreg_field::read` はコールバックを先に、メソッドを後に呼びます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_VREG_FIELD_POST_ORDER` を定義すると期待値と一致しました。

[REG-HOOK-ORDER](reg-hook-order.ja.md) で説明した [`ral_hook_controls.sv`](ral_hook_controls.sv) では、仮想フィールド `vf` に post のメソッド（記録の `m`）とコールバック（`k`）があります。
公式版と互換モードのビルドは同じ行を出しました。

| アクセス | 公式版 | 修正モード |
|---|---|---|
| フィールドの書き込みと読み出し | `mk`、`mk` | `km`、`km` |
| 仮想レジスターの書き込みと読み出し | `km`、`km` | 同じ |

保存した値と返した値は、どちらのビルドでも同じでした。
互換モードのビルドが、元に戻した変更の役を果たします。
メソッドを省く変異では、フィールドの2行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0088 までの全件の結果は [PREDICTOR-TARGET](predictor-target.ja.md#全件比較) にあります。

## 制限

- 知られている制限はありません。

## 再現方法

ビルドは [PREDICTOR-TARGET](predictor-target.ja.md#再現方法) のとおりに用意します。`ral_hook_controls.sv` の手順もそこにあります。
