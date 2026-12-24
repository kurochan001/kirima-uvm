# M3 RAL REG-FIELD-BY-NAME — レジスターのフィールドを名前で探す

[English](reg-field-by-name.md) · [パッチ 0069](../patches/0069-register-field-by-name.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.4.3.12 によれば、`uvm_reg::get_field_by_name` はレジスターの中から指定した名前のフィールドを探し、見つからないときだけ null を返します。
UVM 2020.3.2 は、`lock_model` が作る完全名の登録簿で名前を探すので、モデルをロックする前はどのフィールドでも警告して null を返します（グループ L023 と L057）。
`uvm_reg_block::get_field_by_name` は、もともとフィールドそのものを順に調べます。

修正モードでは、[0069](../patches/0069-register-field-by-name.patch) により、`get_field_by_name` がまずレジスターのフィールドを、名前を書かれたとおりに比べて調べ、見つからなければ登録簿を使います。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

2つのグループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_REG_FIELD_BY_NAME` を定義すると期待値と一致しました。

[MEM-LOCATION-OFFSET](mem-location-offset.ja.md) で説明した [`ral_query_controls.sv`](ral_query_controls.sv) では、レジスター `a` にフィールド `lo` と `hi` が、レジスター `b` にフィールド `lo` と `Lo` があります。
公式版と互換モードのビルドは同じ行を出しました。

| 検索 | 公式版 | 修正モード |
|---|---|---|
| ロックの前に4つのフィールド | null、警告4件 | それぞれのフィールド、警告なし |
| ロックの前に `a` で `LO` | null、警告1件 | 同じ |
| ロックの後のフィールドと、`b` で `hi` | それぞれのフィールド。`hi` は null と警告1件 | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
大文字と小文字を区別せずに比べる変異は捉えました。`b` の `Lo` が `lo` を返し、`a` の `LO` が警告なしに `lo` を返しました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0079 までの全件比較の結果は [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#全件比較) にあります。

## 制限

- 知られている制限はありません。

## 再現方法

ビルドは [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#再現方法) のとおりに用意します。`ral_query_controls.sv` の手順もそこにあります。
