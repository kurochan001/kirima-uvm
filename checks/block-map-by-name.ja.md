# M3 RAL BLOCK-MAP-BY-NAME — サブブロックのマップを名前で探す

[English](block-map-by-name.md) · [パッチ 0078](../patches/0078-block-map-by-name.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.1.3.13 によれば、`uvm_reg_block::get_map_by_name` は、ブロックのマップにその名前がなければ、サブブロックからその名前のマップを探し、最初に見つけたものを返します。
UVM 2020.3.2 はブロックのマップとそのサブマップしか探さないので、ブロックのマップのサブマップでないサブブロックのマップは見つかりません（グループ L109）。

修正モードでは、[0078](../patches/0078-block-map-by-name.patch) により、どちらの探索でも名前が見つからないとき、`get_map_by_name` は `UVM_HIER` を付けた `get_blocks` の順にサブブロックのマップを調べます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_BLOCK_MAP_BY_NAME` を定義すると期待値と一致しました。

[MEM-LOCATION-OFFSET](mem-location-offset.ja.md) で説明した [`ral_query_controls.sv`](ral_query_controls.sv) では、ルートのブロックにサブブロック `first` と `second` が、`first` にサブブロック `deep` があり、`first` と `second` はどちらも `twin` という名前のマップを持ちます。
`second` のマップ `sub` はルートのマップのサブマップで、`deep` もマップ `sub` を持ちます。
公式版と互換モードのビルドは同じ行を出しました。

| 検索 | 公式版 | 修正モード |
|---|---|---|
| ルートで、自分のマップと `sub` | 見つかる。`sub` はサブマップを通じて `second` のもの | 同じ |
| ルートで、`first` のマップ、`deep` のマップ、`twin` | null、警告3件 | 見つかる。`twin` は `first` のもの |
| `first` で、`deep` のマップ、自分の `twin`、ルートのマップ | null と警告1件、見つかる、null と警告1件 | 見つかる、見つかる、null と警告1件 |

互換モードのビルドが、元に戻した変更の役を果たします。
直下のサブブロックだけを調べる変異は捉えました。ルートから `deep` のマップが見つかりませんでした。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0079 までの全件比較の結果は [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#全件比較) にあります。

## 制限

- サブブロックのマップは、ブロックのマップのサブマップの後に調べるので、その名前のサブマップが先に見つかります。1行目では、ルートは `deep` の `sub` ではなく、サブマップを通じて `second` の `sub` を見つけました。

## 再現方法

ビルドは [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#再現方法) のとおりに用意します。`ral_query_controls.sv` の手順もそこにあります。
