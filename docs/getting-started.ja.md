# はじめて使う

[English](getting-started.md) · [README](../README.ja.md) · [修正モードで変わること](fix-mode-changes.ja.md) · [なぜ速くなるのか](speedups.ja.md) · [FAQ](faq.ja.md)

ライブラリを入手し、小さなテストを両方のモードで動かし、自分のテストベンチで使うまでの手引きです。
コマンドはどれも、公開した配布物を使い、macOS arm64 の Verilator 5.054 と [kirimasim](https://github.com/kurochan001/kirimasim) 0.7.2 で実行して確かめました。

## 1. モードを選ぶ

![公式版と135件のパッチから1つのソースを作る。マクロがなければ互換モード、KIRIMA_UVM_FIX_ALL を定義すれば修正モードになる。](diagrams/modes.ja.svg)

| したいこと | モード | 定義するマクロ |
|---|---|---|
| 結果を変えずに、テストベンチを速くしたい | 互換モード | なし |
| 規格により近いライブラリで、テストベンチがどう動くかを見たい | 修正モード | `KIRIMA_UVM_FIX_ALL` |
| 必要な修正だけを入れたい | 個別の修正 | `KIRIMA_UVM_FIX_<項目>`。[マクロの一覧](fix-mode-changes.ja.md#マクロの一覧)から選ぶ |

迷ったら、互換モードから始めてください。
どれだけ速くなるかは、[テストベンチの内容](speedups.ja.md#自分のテストベンチで効くか)によります。

## 2. ライブラリを入手する

1つの配布物に両方のモードが入っています。
3行目のコマンドはハッシュを公開したものと比べます。`OK` と表示されることを確かめてください。
Linux では、`shasum -a 256` の代わりに `sha256sum` を使います。

```sh
curl -LO https://github.com/kurochan001/kirima-uvm/releases/download/v2020.3.2-1/kirima-uvm-2020.3.2-1.tar.gz
curl -LO https://github.com/kurochan001/kirima-uvm/releases/download/v2020.3.2-1/kirima-uvm-2020.3.2-1.tar.gz.sha256
shasum -a 256 -c kirima-uvm-2020.3.2-1.tar.gz.sha256
tar -xzf kirima-uvm-2020.3.2-1.tar.gz
export UVM_HOME="$PWD/kirima-uvm-2020.3.2-1"
```

すべての版は[リリースのページ](https://github.com/kurochan001/kirima-uvm/releases)にあります。
公式版とパッチから[自分で作る](../release/BUILD.ja.md)こともできます。

## 3. 小さなテストを動かす

次の内容を `hello.sv` として保存します。
このテストは、空のキューから要素を取り出します。
規格の 11.3.2.8 と 11.3.2.9 はこの場合に警告を求めていますが、公式版は何も報告しません。

```systemverilog
module top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class hello extends uvm_test;
    `uvm_component_utils(hello)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      uvm_queue #(int) q = new("q");
      phase.raise_objection(this);
      void'(q.pop_front());  // the queue is empty
      `uvm_info("HELLO", "the library runs", UVM_NONE)
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("hello");
endmodule
```

Verilator の互換モード：

```sh
verilator --binary --timing --timescale 1ns/1ps -Wno-fatal --Mdir obj_compat \
  +incdir+$UVM_HOME/src +define+UVM_NO_DPI \
  $UVM_HOME/src/uvm_pkg.sv hello.sv --top-module top
./obj_compat/Vtop
```

kirimasim の互換モード：

```sh
kirimasim --timescale=1ns/1ps +incdir+$UVM_HOME/src -DUVM_NO_DPI \
  $UVM_HOME/src/uvm_pkg.sv hello.sv
```

修正モードでは、Verilator に `+define+KIRIMA_UVM_FIX_ALL` を加え、出力先も `--Mdir obj_fix` のように分けます。kirimasim には `-DKIRIMA_UVM_FIX_ALL` を加えます。
違いは、どちらのシミュレータでも同じです。

| 出力 | 互換モード | 修正モード |
|---|---|---|
| `[HELLO] the library runs` | 出る | 出る |
| `[QUEUEPOP] pop_front: queue is empty. Returning the default value` | 出ない | 出る |
| 集計の `UVM_WARNING :` | 2 | 3 |

残りの2件の警告 `NO_DPI_USED` と `NO_VISIT_CHECK` は、`UVM_NO_DPI` を指定したときに公式版も出すものです。
互換モードの kirimasim は、空のキューについてシミュレータ自身の警告を出します。これは UVM のメッセージではないので、レポートキャッチャーには届きません。
詳しくは[この修正のページ](../checks/queue-empty.ja.md)にあります。

## 4. 自分のテストベンチで使う

1. 公式版でテストベンチを実行し、ログを残します。
2. ライブラリのパスを `UVM_HOME` に変えます。マクロは定義しません。テストベンチのコードを変える必要はありません。
3. 同じシードで実行し、ログを比べます。メッセージにはライブラリのパスが入るので、先に取り除きます。

```sh
sed -E 's|[^ ]*/src/|src/|g' official.log > a.txt
sed -E 's|[^ ]*/src/|src/|g' kirima.log > b.txt
diff a.txt b.txt
```

実行時間やコマンド行を含む行は、違っていてもかまいません。シミュレータ自身の警告では、同じ行の列番号が違うことがあります。
UVM のメッセージ、乱数の値、順序が違うときは、[報告](../CONTRIBUTING.ja.md)をお願いします。互換モードでは変わらないはずのものです。

修正モードでは、ライブラリとテストベンチの両方のコンパイルに `KIRIMA_UVM_FIX_ALL` を定義します。どちらもライブラリのマクロを読み込むためです。

## 5. 修正モードで新しいエラーが出たら

修正モードは動作を意図的に変えます。新しいメッセージが、テストベンチの問題を示していることもあります。

1. メッセージの ID や状況を、[修正モードで変わること](fix-mode-changes.ja.md)で探します。
2. その修正のマクロだけを定義して、原因を確かめます。
3. テストベンチを直すか、その修正を外します。

`KIRIMA_UVM_FIX_ALL` から一部だけを外す指定はありません。1件を外すには、残りをすべて定義します。
次の例は `QUEUE_EMPTY` を外し、残りの124個のマクロを定義します。

```sh
grep -ho '^`define KIRIMA_UVM_FIX_[A-Z0-9_]*$' "$UVM_HOME"/src/kirima/fix_*.svh |
  awk '{print "-D" $2}' | grep -v -e '_SVH$' -e QUEUE_EMPTY > fixes.txt
kirimasim --timescale=1ns/1ps +incdir+$UVM_HOME/src -DUVM_NO_DPI $(cat fixes.txt) \
  $UVM_HOME/src/uvm_pkg.sv hello.sv
```

## うまくいかないとき

| 症状 | 原因 | 対処 |
|---|---|---|
| macOS で DPI のコードをコンパイルすると、`malloc.h` が見つからない | 公式版の C のコードが、macOS にないヘッダを読み込む | 例のように `UVM_NO_DPI` を定義する |
| `NO_DPI_USED` や `NO_VISIT_CHECK` が出る | `UVM_NO_DPI` を指定したときの、公式版のメッセージ | 対処は不要 |
| 修正モードにしても何も変わらない | コンパイルを何回かに分けていて、一部にしかマクロを渡していない | `uvm_pkg.sv` をコンパイルするときと、`uvm_macros.svh` を読み込むときのすべてに渡す |
| kirimasim で `uvm_sequence_library` が使えない | このクラスの2つの構文に対応していない | Verilator を使う |
| `uvm_reg_mem_built_in_seq` を生成できない | 規格では抽象クラスで、[0005](../checks/virtual.ja.md) もそうしている | 派生クラスを作る |

## 次に読むもの

- [なぜ速くなるのか、自分のテストベンチで効くか](speedups.ja.md)
- [修正モードで変わること](fix-mode-changes.ja.md)
- [確認したことと、していないこと](compatible-build.ja.md#確認していないこと)
