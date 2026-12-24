# M3 RAL COVERAGE-PREVIOUS — set_coverage が返す値

[English](coverage-previous.md) · [パッチ 0070](../patches/0070-coverage-previous-models.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.1.4.5、18.4.7.6、18.6.8.5 によれば、ブロック、レジスター、メモリーの `set_coverage` は、呼び出しの前に測定が有効だったカバレッジモデルの和を返します。
UVM 2020.3.2 は、呼び出しの後に有効なモデルを返します（グループ L110、L112、L122、L124）。

修正モードでは、[0070](../patches/0070-coverage-previous-models.patch) により、3つのメソッドが呼ばれたときに有効だったモデルを覚えておき、それを返します。
有効にするモデルと、ブロックがレジスター、メモリー、ブロックに対して行う呼び出しは変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

4つのグループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_COVERAGE_PREVIOUS` を定義すると期待値と一致しました。

[MEM-LOCATION-OFFSET](mem-location-offset.ja.md) で説明した [`ral_query_controls.sv`](ral_query_controls.sv) では、レジスターはモデル `UVM_CVR_REG_BITS`（1）と `UVM_CVR_FIELD_VALS`（4）を、メモリーとブロックは `UVM_CVR_ADDR_MAP`（2）を持ち、1行が一続きの呼び出しです。
公式版と互換モードのビルドは同じ行を出しました。

| 呼び出し | 公式版 | 修正モード |
|---|---|---|
| レジスター：ビット、すべて、なし、なし | `1 5 0 0` | `0 1 5 0` |
| メモリー：すべて、フィールドの値、アドレスマップ | `2 0 2` | `0 2 0` |
| ルートのブロック：すべて、ビット。続いて子のブロック：なし | `2 0 0` | `0 2 0` |

それぞれの呼び出しの後に有効なモデルは、どちらのビルドでも同じでした。
互換モードのビルドが、元に戻した変更の役を果たします。
求められたモデルを返す変異は、3行すべてで捉えました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0079 までの全件比較の結果は [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#全件比較) にあります。

## 制限

- 公式版と同じく、ブロックが返すのは自分のモデルだけで、レジスターとメモリーのモデルは含みません。

## 再現方法

ビルドは [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#再現方法) のとおりに用意します。`ral_query_controls.sv` の手順もそこにあります。
