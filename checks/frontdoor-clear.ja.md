# M3 READ FRONTDOOR-CLEAR — レジスターのフロントドアの解除

[English](frontdoor-clear.md) · [パッチ 0114](../patches/0114-frontdoor-clear.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.4.5.1 によれば、利用者が定義したフロントドアがなければ、`get_frontdoor` は null を返します。
18.4.5.2 には、`set_frontdoor` に null を渡したときの動作が書かれていません。
UVM 2020.3.2 では、`uvm_mem` のメソッドはフロントドアを外し、`uvm_reg` のメソッドは null のハンドルにアクセスしてシミュレーションを止めます（グループ I002）。

修正モードでは、[0114](../patches/0114-frontdoor-clear.patch) により、レジスターのフロントドアも外れます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FRONTDOOR_CLEAR` を定義すると期待値と一致しました。

[`frontdoor_clear_controls.sv`](frontdoor_clear_controls.sv) では、2つのマップにあるレジスターに2つのフロントドアを、別のレジスターとメモリーに3つ目のフロントドアを設定します。
公式版と互換モードのビルドは同じ4行を出し、レジスターで最初に `set_frontdoor(null)` を呼んだところで、null のハンドルへのアクセスとして止まりました。
修正モードの結果は次のとおりです。

| 手順 | 結果 |
|---|---|
| メモリーに null | 公式版と同じく外れる |
| レジスターの1つのマップに null | そのマップだけ外れ、もう1つのマップでは残って書き込みに使われる |
| 別のレジスターに null | 外れる |
| 最初のレジスターに再び設定 | 設定したものが返り、書き込みに使われる |

互換モードのビルドが、元に戻した変更の役を果たします。
null を無視する変異では、3行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0117 までの全件の結果は [EVENT-POOL-DEFAULTS](event-pool-defaults.ja.md#全件比較) にあります。

## 再現方法

ビルドは [EVENT-POOL-DEFAULTS](event-pool-defaults.ja.md#再現方法) のとおりに用意します。`frontdoor_clear_controls.sv` の手順もそこにあります。
