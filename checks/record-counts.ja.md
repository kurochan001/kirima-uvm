# M3 TEXT RECORD-COUNTS — ストリームとレコーダーの数

[English](record-counts.md) · [パッチ 0101](../patches/0101-record-counts.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 7.1.4.2 と 7.2.5.2 によれば、`get_streams` と `get_recorders` は、値を入れたキューの大きさを返します。
宣言はどちらも `function unsigned` で、SystemVerilog では1ビットの戻り値になります。
UVM 2020.3.2 もこの宣言なので、大きさの最下位ビットだけを返します（グループ I017）。

修正モードでは、[0101](../patches/0101-record-counts.patch) により、どちらも `int unsigned` を返します。
仮想メソッドではないので、派生クラスを変える必要はありません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_RECORD_COUNTS` を定義すると期待値と一致しました。

[`read_base_controls.sv`](read_base_controls.sv) では、1つのデータベースにストリームを、1つのストリームにレコーダーを順に開きます。
公式版と互換モードのビルドは同じ行を出しました。

| キューの要素数 | 公式版の戻り値 | 修正モードの戻り値 |
|---|---|---|
| 0 | 0 | 0 |
| 1 | 1 | 1 |
| 2 | 0 | 2 |
| 3 | 1 | 3 |
| 4（ストリーム） | 0 | 4 |

互換モードのビルドが、元に戻した変更の役を果たします。
2ビットを返す変異では、ストリームが4つのときの行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0110 までの全件の結果は [PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) にあります。

## 制限

- 宣言は、規格に印刷されたものと異なります。印刷された宣言では大きさを返せません。

## 再現方法

ビルドは [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) のとおりに用意します。`read_base_controls.sv` の手順もそこにあります。
