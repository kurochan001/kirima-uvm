# Kirima UVM 2020.3.2-2

[English](README.md)

[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm)（IEEE 1800.2-2020 のライブラリ）を変更した版です。
[Kirima UVM](https://github.com/kurochan001/kirima-uvm) のパッチ 0001 から 0135 を適用しています。
Accellera と IEEE が作ったものでも、認めたものでもありません。開発版です。

1つのソースに2つのモードがあります。

| モード | 選び方 | 動作 |
|---|---|---|
| 互換モード | 何も定義しない | 公式版と同じ動作で、処理を速くした |
| 修正モード | `KIRIMA_UVM_FIX_ALL` を定義する | 規格に合わせる125件の修正を加える |

修正は1つずつ選ぶこともできます。
`src/kirima/fix_<task>.svh` がそれぞれ1つの修正を説明し、`KIRIMA_UVM_FIX_QUEUE_EMPTY` のようなマクロの名前を示します。

## 使い方

`UVM_HOME` にこのディレクトリを設定し、テストベンチより先に `src/uvm_pkg.sv` をコンパイルします。

```sh
verilator --binary --timing --timescale 1ns/1ps -Wno-fatal +incdir+$UVM_HOME/src \
  +define+UVM_NO_DPI $UVM_HOME/src/uvm_pkg.sv top.sv --top-module top
kirimasim --timescale=1ns/1ps +incdir+$UVM_HOME/src -DUVM_NO_DPI \
  $UVM_HOME/src/uvm_pkg.sv top.sv
```

修正モードでは、Verilator に `+define+KIRIMA_UVM_FIX_ALL`、kirimasim に `-DKIRIMA_UVM_FIX_ALL` を加えます。
この定義は、`uvm_pkg.sv` とテストベンチの両方のコンパイルに必要です。

例では DPI のコードを使っていません。
使う場合は、公式版と同じように `src/dpi/uvm_dpi.cc` をコンパイルし、`UVM_NO_DPI` を外します。
macOS では、公式版の C のコードが `malloc.h` を読み込むため、そのままではコンパイルできません。

## 確かめたこと

- **互換モード**：kirimasim 0.7.0 と 0.7.2、Verilator 5.054 でのどの比較でも、出力は公式版と同じでした。[評価](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/docs/compatible-build.ja.md)
- **修正モード**：[kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests) の2,829件のうち、kirimasim で2,620件が一致しました。公式版より306件多く、一致していたテストで失敗に変わったものはありません。[評価](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/docs/fix-build.ja.md)
- **iverilog-uvm と Xezim**：小さなテストが両方のモードで動きました。修正モードでは、iverilog-uvm で2,829件のうち2,576件が一致しました。Xezim では関係する194件だけを実行し、178件が一致しました。公式版との全件の比較はまだです。[記録](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/checks/n5.ja.md)

## 2020.3.2-1 からの変更

- 修正モードを iverilog-uvm で読み込めるようにしました（0075 と 0077）。2020.3.2-1 では構文エラーで止まります。
- Xezim の修正モードで失敗していた、TLM のレジスタアダプタとシーケンスライブラリの巡回選択を直しました（0075 と 0129）。
- 互換モードのコードは、前処理をすると 2020.3.2-1 と同じです。

## 使う前に

- 上に挙げたもの以外のシミュレータでは実行していません。商用シミュレータは対象外で、動くかどうかは未確認です。
- テストで出力が同じでも、すべてのテストベンチで同じ動作になるとは限りません。
- 修正モードは動作を意図的に変えます。公式版の動作に頼るテストベンチでは、新しいエラーが出たり、実行の順序が変わったりします。
- 規格への適合を示すものではありません。テストの期待値は AI で導き、AI で見直したもので、規格と照らして人が承認したものではありません。

## ファイルとライセンス

- `src/` と `compat/` は公式版のファイルです。変更したファイルには、先頭の近くにその旨を書いています。独自のファイルは `src/kirima/` にあります。
- `LICENSE.txt`（Apache-2.0）と `NOTICE.txt` は公式版のもので、変更したものを含めて公式版のファイルに適用されます。
- `LICENSE-KIRIMA.txt`（Apache-2.0 WITH LLVM-exception）は、独自のファイルに適用されます。
- `DEVIATIONS.md` と `README.accellera.md` は公式版の説明です。公式版の HTML の文書は入れていません。
- `KIRIMA.json` に、公式版のアーカイブと全パッチの名前とハッシュがあります。[作り方](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/release/BUILD.ja.md)のとおりに、そこからこの配布物を作り直せます。

問題は Accellera ではなく、[Kirima UVM の issue](https://github.com/kurochan001/kirima-uvm/issues) に報告してください。
