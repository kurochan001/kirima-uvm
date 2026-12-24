# M2 VIRTUAL — 組み込みのレジスタ検査シーケンスは virtual クラス

[English](virtual.md) · [パッチ 0005](../patches/0005-built-in-seq-virtual.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 の E.8.1 は、`uvm_reg_mem_built_in_seq` を `virtual class` として宣言しています。
テストは派生クラスで、実行する組み込みの検査を選びます。B.2.1.2 は、virtual クラスをファクトリに登録するための `` `uvm_object_abstract_utils `` を定めています。

UVM 2020.3.2 は、このクラスを `virtual` なしで宣言し、`` `uvm_object_utils `` で登録しています。
そのためコードから直接生成でき、ファクトリも型や名前から生成します。

修正モードでは、[0005](../patches/0005-built-in-seq-virtual.patch) がこのクラスを `virtual` として宣言し、`` `uvm_object_abstract_utils `` で登録します。
派生クラスの宣言と生成はこれまでどおりです。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

この修正は、公式版が受け付けるコードを拒否します。`uvm_reg_mem_built_in_seq` を自分で生成するテストベンチは、修正モードではコンパイルできません。
ファクトリで生成するテストベンチは、派生クラスへの上書きがなければ `null` とエラーを受け取ります。
`KIRIMA_UVM_FIX_ALL` や `KIRIMA_UVM_FIX_VIRTUAL` は、E.8.1 に従うコードにだけ使ってください。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

[固定スイートのテスト](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction.sv)は、このクラスを直接生成し、コンパイルエラーを期待します。
公式版と互換モードのビルドは受け付けました。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_VIRTUAL` を定義すると、kirimasim は生成の行で、virtual クラス `uvm_reg_mem_built_in_seq` のインスタンスは作れないと報告しました。
このクラスを使うスイートの他の28件は派生クラスを使っており、3つのビルドすべてで同じ `UT:` 行を出しました。

[`virtual_controls.sv`](virtual_controls.sv) は、両モードでコンパイルできるコードだけを使います。

| 手順 | 公式版、互換モード | 修正モード |
|---|---|---|
| 派生クラスを自分の `type_id` で生成 | 生成され、`tests` はすべて1 | 同じ |
| 上書きなしで `type_id::create` | `uvm_reg_mem_built_in_seq` | `null`。`UVM/ABST_RGTRY/CREATE_ABSTRACT_OBJ` と、kirimasim では `FCTTYP` |
| 上書きなしで名前から生成 | `uvm_reg_mem_built_in_seq` | `null`。`UVM/ABST_RGTRY/CREATE_ABSTRACT_OBJ` |
| 派生クラスへの型の上書きをして `type_id::create` | 派生クラス | 同じ |
| 登録された型名 | `uvm_reg_mem_built_in_seq` | 同じ |

Verilator 5.054 で公式版と修正モードのビルドに対照をビルドしました。公式版では kirimasim と同じ `UT:` 行を出しました。
修正モードのビルドでは2番目の手順だけが異なり、`FCTTYP` なしで `CREATE_ABSTRACT_OBJ` を報告しました。登録の仕組みは `null` の結果を要求された型にキャストし、このキャストが Verilator では成功し、kirimasim では失敗するためです。ハンドルはどちらでも `null` です。

全件比較では、0001 から 0007 までのビルドを公式版、および 0001 から 0003 までの修正モードのビルドと比べました（[詳細](map.ja.md#全件比較)）。
互換モードのビルドは判定、理由、出力全体のすべてで公式版と一致しました。修正モードで 0005 が変えたのは対象のテストだけで、期待値と一致するようになりました。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v5$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch patches/0004-reg-fifo-construction.patch \
    patches/0005-built-in-seq-virtual.patch
done
for lib in 2020.3.2 2020.3.2-v5compat 2020.3.2-v5fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=virtual_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/virtual_controls.sv | grep '^UT:'
done
```

0001 から 0007 までの全件比較の手順は [MAP](map.ja.md#再現方法) にあります。
