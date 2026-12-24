# M3 READ ROOT-SEQUENCE — 親のないシーケンスのルート

[English](root-sequence.md) · [パッチ 0112](../patches/0112-root-sequence.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.1.2.12 と 14.1.2.13 はルートシーケンスについて定め、14.2.3.1 は、親のないシーケンスをルートシーケンスとしています。
UVM 2020.3.2 では、このようなシーケンスの `get_root_sequence` は null を、`get_root_sequence_name` は空文字列を返します（グループ I004）。

修正モードでは、[0112](../patches/0112-root-sequence.patch) により、そのシーケンス自身と、その名前を返します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ROOT_SEQUENCE` を定義すると期待値と一致しました。

[`base_limit_controls.sv`](base_limit_controls.sv) では、3つのシーケンスと1つのアイテムを親子にします。
公式版と互換モードのビルドは同じ行を出しました。

| オブジェクト | 公式版 | 修正モード |
|---|---|---|
| 親のないシーケンス | null、空の名前 | 自分自身とその名前 |
| 親を外したシーケンス | null、空の名前 | 自分自身とその名前 |
| 子、その子、さらにそのアイテム | 先頭のシーケンス | 同じ |
| 親のないアイテム | null、空の名前 | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
どのシーケンスも自分自身をルートとする変異では、4行が変わりました。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ34行を出しました。

0001 から 0117 までの全件の結果は [EVENT-POOL-DEFAULTS](event-pool-defaults.ja.md#全件比較) にあります。

## 制限

- 結果が null かどうかでルートシーケンスを見分けるコードは、そのシーケンス自身と比べるか、`get_parent_sequence` を使う必要があります。

## 再現方法

ビルドは [EVENT-POOL-DEFAULTS](event-pool-defaults.ja.md#再現方法) のとおりに用意します。`base_limit_controls.sv` の手順もそこにあります。
