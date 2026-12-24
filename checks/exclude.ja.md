# M2 EXCLUDE — 結合アクセスシーケンスでのブロックの除外

[English](exclude.md) · [パッチ 0006](../patches/0006-access-seq-block-exclusion.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 の E.3.3 は `uvm_reg_mem_access_seq` を定めています。ブロックのレジスタに `uvm_reg_access_seq`（E.3.2）を、メモリに `uvm_mem_access_seq`（E.5.2）を実行するシーケンスです。
`NO_REG_TESTS` か `NO_REG_ACCESS_TEST` の属性を持つブロックとレジスタは検査しません。

UVM 2020.3.2 は、レジスタの部分の前でしか `NO_REG_ACCESS_TEST` を確かめません。
その属性を持つブロックでも、`NO_MEM_ACCESS_TEST` がなければメモリの部分が動きます。`uvm_mem_access_seq` も、`NO_REG_ACCESS_TEST` を持つ子ブロックに入ります。

修正モードでは、[0006](../patches/0006-access-seq-block-exclusion.patch) が `uvm_reg_mem_access_seq` だけを変更します。
ブロックが `NO_REG_ACCESS_TEST` を持つときは、`reset_blk` フックの呼び出しを含め、メモリの部分を飛ばします。
メモリの部分では、その属性を持つ子ブロックも飛ばす `uvm_mem_access_seq` の派生クラスを動かします。派生クラスは独自の型を登録しないので、シーケンスの型名はこれまでどおり `uvm_mem_access_seq` です。
E.5.2 は `NO_REG_ACCESS_TEST` を挙げていないため、単独で使う `uvm_mem_access_seq` は変えていません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

[固定スイートのテスト](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uE/test_combined_access_wrapper_honors_block_exclusion_with_direct_controls.sv)は、ブロックに `NO_REG_ACCESS_TEST` を設定して結合シーケンスを動かし、その後レジスタとメモリを直接検査します。
公式版では結合シーケンスがメモリにアクセスしました（`skipped 0`）。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_EXCLUDE` を定義すると何もアクセスせず、出力が期待値と一致しました。
アクセス系と組み込みのシーケンスを使うスイートの39件では、互換モードのビルドはすべてで公式版と同じ `UT:` 行を出しました。
修正モードのビルドで変わったのは、このテストと [VIRTUAL](virtual.ja.md) の直接生成のテストだけでした。

[`exclude_controls.sv`](exclude_controls.sv) は、レジスタ `r0` とメモリ `m0` を持つブロックと、`r1` と `m1` を持つ子ブロック `sub` を作り、場合ごとに結合シーケンスを動かします。

| 属性 | 公式版、互換モード | 修正モード |
|---|---|---|
| なし | `m0 m1 r0 r1`、`reset_blk` は2回 | 同じ |
| ブロックに `NO_REG_ACCESS_TEST` | `m0 m1`、`reset_blk` は1回 | アクセスなし、`reset_blk` は呼ばない |
| `sub` に `NO_REG_ACCESS_TEST` | `m0 m1 r0` | `m0 r0` |
| ブロックに `NO_MEM_ACCESS_TEST` | `r0 r1` | 同じ |
| `sub` に `NO_REG_TESTS` | `m0 r0` | 同じ |

どの場合も、ライブラリが利用者のフロントドアごとに出すロックの警告以外に、警告もエラーもありませんでした。
メモリの部分の前の確認を外した修正モードの版は、2番目の場合で `reset_blk` を1回呼びました。派生クラスを使わない版は、3番目の場合で `m1` にアクセスしました。
Verilator 5.054 で公式版と修正モードのビルドに対照をビルドすると、どちらも kirimasim と同じ `UT:` 行を出しました。

全件比較では、0001 から 0007 までのビルドを公式版、および 0001 から 0003 までの修正モードのビルドと比べました（[詳細](map.ja.md#全件比較)）。
互換モードのビルドは判定、理由、出力全体のすべてで公式版と一致しました。修正モードで 0006 が変えたのは対象のテストだけで、期待値と一致するようになりました。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "e6$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch patches/0004-reg-fifo-construction.patch \
    patches/0005-built-in-seq-virtual.patch patches/0006-access-seq-block-exclusion.patch
done
for lib in 2020.3.2 2020.3.2-e6compat 2020.3.2-e6fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=exclude_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/exclude_controls.sv | grep '^UT:'
done
```

0001 から 0007 までの全件比較の手順は [MAP](map.ja.md#再現方法) にあります。
