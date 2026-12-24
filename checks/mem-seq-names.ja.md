# M3 RAL MEM-SEQ-NAMES — 1つのメモリーのシーケンスの既定の名前

[English](mem-seq-names.md) · [パッチ 0072](../patches/0072-memory-sequence-names.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 E.5.1.3 と E.6.1.3.1 は、`uvm_mem_single_access_seq` と `uvm_mem_single_walk_seq` のコンストラクターに、既定の名前 `"uvm_mem_single_access_seq"` と `"uvm_mem_single_walk_seq"` を与えています。
UVM 2020.3.2 は `"uam_mem_single_access_seq"` と `"uvm_mem_walk_seq"` を使います（グループ L152 と L153）。

修正モードでは、[0072](../patches/0072-memory-sequence-names.patch) により、2つのコンストラクターが規格の既定の名前を使います。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

2つのグループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_MEM_SEQ_NAMES` を定義すると期待値と一致しました。

[`ral_mem_seq_controls.sv`](ral_mem_seq_controls.sv) は、名前なしで作った4つのメモリーのシーケンスと、名前を付けて作った1つの名前を出します。
1つのメモリーのシーケンス2つについて、公式版は `uam_mem_single_access_seq` と `uvm_mem_walk_seq` を、修正モードは `uvm_mem_single_access_seq` と `uvm_mem_single_walk_seq` を出しました。
ブロックのシーケンスは `uvm_mem_access_seq` と `uvm_mem_walk_seq` のままで、付けた名前も保たれました。
互換モードのビルドは公式版と同じ行を出し、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0079 までの全件比較の結果は [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#全件比較) にあります。

## 制限

- 知られている制限はありません。ブロックのシーケンスは、1つのメモリーのシーケンスを自分の名前で作るので、その名前は変わりません。

## 再現方法

ビルドは [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#再現方法) のとおりに用意します。`ral_mem_seq_controls.sv` の手順もそこにあります。
