# M3 RECORD PRINTER-COLUMNS — ツリーと行のプリンターの型とサイズ

[English](printer-columns.md) · [パッチ 0097](../patches/0097-printer-columns.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.2.5.2 と 16.2.5.3 によれば、プリンターは、止めない限り型名とサイズを印刷します。
UVM 2020.3.2 では、`uvm_line_printer` の基底でもある `uvm_tree_printer` のコンストラクターが、両方を止めます（グループ L013）。

修正モードでは、[0097](../patches/0097-printer-columns.patch) により、両方を有効のままにします。
`uvm_resource_pool` が自分の報告に使うツリープリンターには公式版の設定を与えるので、`print_resources` と `dump` の出力は変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PRINTER_COLUMNS` を定義すると期待値と一致しました。

[`base_policy_controls.sv`](base_policy_controls.sv) では、整数2つと子を持つオブジェクトを印刷します。
公式版と互換モードのビルドは同じ行を出しました。

| プリンター | 公式版 | 修正モード |
|---|---|---|
| ツリーと行、既定 | `first: 'h1` | `first: (integral) (32) 'h1` |
| ツリーと行、両方を止めたとき | `first: 'h1` | 同じ |
| 表、既定 | 型とサイズあり | 同じ |
| `print_resources` と `dump` | 公式版の文字列 | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異では、リソースの報告でサイズの設定を省くと2行、型の設定を省くと1行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ27行を出しました。

0001 から 0100 までの全件の結果は [CORE-SERVICE-BASE](core-service-base.ja.md#全件比較) にあります。

## 制限

- ツリーと行のプリンターの既定の出力が変わります。公式版の文字列にするには、`set_type_name_enabled(0)` と `set_size_enabled(0)` を呼びます。

## 再現方法

ビルドは [CORE-SERVICE-BASE](core-service-base.ja.md#再現方法) のとおりに用意します。`base_policy_controls.sv` の手順もそこにあります。
