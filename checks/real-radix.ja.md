# M3 CORE REAL-RADIX — 実数のフィールドの基数

[English](real-radix.md) · [パッチ 0044](../patches/0044-field-real-radix.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 B.2.2 によれば、フィールドマクロの `FLAG` が基数を選びます。F.2.1.5 は `UVM_REAL` を `%g`、`UVM_REAL_DEC` を `%f`、`UVM_REAL_EXP` を `%e` と定めています。
UVM 2020.3.2 は `` `uvm_field_real `` のフィールドを常に `print_real` で出し、`print_real` は値を `%f` で書式化するので、`UVM_REAL` と `UVM_REAL_EXP` は効きません（グループ L065）。

修正モードでは、[0044](../patches/0044-field-real-radix.patch) により、`` `uvm_field_real `` は `UVM_REAL` か `UVM_REAL_EXP` のフィールドを、`print_real` が `%f` で出すのと同じく型 `real`、サイズ64で、値を `%g` か `%e` で書式化して `print_generic` で出します。
`UVM_REAL_DEC` か基数なしのフィールドは引き続き `print_real` で出します。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_REAL_RADIX` を定義すると期待値と一致しました。
`` `uvm_field_real `` か実数の基数を使うスイートのほかの214件は、0001 から 0044 までのビルドでどちらのモードでも同じ結果でした。

[`real_radix_controls.sv`](real_radix_controls.sv) は、基数のフラグごとに実数のフィールドを2つ持つオブジェクトを出力します。
プリンターは各要素の型、サイズ、値を保持し、`print_real` の呼び出しを数えます。公式版と互換モードのビルドは同じ行を出しました。

| フィールド | 公式版 | 修正モード |
|---|---|---|
| 基数なし、1.25 と 125000000 | `1.250000`、`125000000.000000` | 同じ |
| `UVM_REAL`、1.25 と 125000000 | `1.250000`、`125000000.000000` | `1.25`、`1.25e+08` |
| `UVM_REAL_DEC`、1.25 と -3500000000 | `1.250000`、`-3500000000.000000` | 同じ |
| `UVM_REAL_EXP`、1.25 と -2.5 | `1.250000`、`-2.500000` | `1.250000e+00`、`-2.500000e+00` |
| `print_real` の呼び出し | 8 | 4 |

どのビルドでも、要素はすべて型 `real`、サイズ64でした。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- `print_real` をオーバーライドしたプリンターは、修正モードでは `UVM_REAL` と `UVM_REAL_EXP` のフィールドを `print_real` ではなく `print_generic` で受け取ります。
- `` `uvm_print_real `` と `print_real` には基数の引数がなく、引き続き `%f` で出します。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c44$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-4]-*.patch
done
for lib in 2020.3.2 2020.3.2-c44compat 2020.3.2-c44fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=real_radix_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/real_radix_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
