# M3 RAL MEM-WALK-EXCLUDE — ブロックをウォークから外すリソース

[English](mem-walk-exclude.md) · [パッチ 0073](../patches/0073-memory-walk-exclusion.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 E.6.2 によれば、`uvm_mem_walk_seq` は、`REG::` 名前空間の `NO_REG_TESTS`、`NO_MEM_TESTS`、`NO_MEM_WALK_TEST` という名前のビットのリソースに完全名が一致するブロックを検査しません。
UVM 2020.3.2 は、メモリーごとには `NO_MEM_WALK_TEST` を調べますが、ブロックには `NO_MEM_WALK_TEST` の代わりに `NO_MEM_ACCESS_TEST` を調べます（グループ L155）。

修正モードでは、[0073](../patches/0073-memory-walk-exclusion.patch) により、シーケンスがブロックの `NO_MEM_WALK_TEST` を調べます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_MEM_WALK_EXCLUDE` を定義すると期待値と一致しました。

[MEM-SEQ-NAMES](mem-seq-names.ja.md) で説明した [`ral_mem_seq_controls.sv`](ral_mem_seq_controls.sv) では、場合ごとに、ユーザーのフロントドアの後ろに8ビットの位置が4つあるメモリーを1つ持つブロックを作り、リソースを1つ設定して、ブロックで `uvm_mem_walk_seq` を実行し、フロントドアへのアクセスを数えます。
公式版と互換モードのビルドは同じ行を出しました。

| リソース | 公式版 | 修正モード |
|---|---|---|
| なし | 読み出し4回、書き込み7回 | 同じ |
| ブロックに `NO_MEM_WALK_TEST` | 読み出し4回、書き込み7回 | アクセスなし |
| ブロックに `NO_MEM_ACCESS_TEST` | アクセスなし | 読み出し4回、書き込み7回 |
| ブロックに `NO_MEM_TESTS` か `NO_REG_TESTS` | アクセスなし | 同じ |
| メモリーに `NO_MEM_WALK_TEST` | アクセスなし | 同じ |
| メモリーに `NO_MEM_ACCESS_TEST` | 読み出し4回、書き込み7回 | 同じ |

どの場合もエラーはありませんでした。
変更はリソースの名前1つで、互換モードのビルドは公式版の名前をコンパイルするので、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0079 までの全件比較の結果は [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#全件比較) にあります。

## 制限

- アクセスの検査だけから外したブロックも、ウォークされるようになりました。`NO_MEM_ACCESS_TEST` でブロックのウォークを飛ばしていたテストには `NO_MEM_WALK_TEST` が要ります。

## 再現方法

ビルドは [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#再現方法) のとおりに用意します。`ral_mem_seq_controls.sv` の手順もそこにあります。
