# M3 BUILD UNPACK-ENUM — 型を渡さない `uvm_unpack_enum`

[English](unpack-enum.md) · [パッチ 0014](../patches/0014-unpack-enum-type.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 B.2.5.7 は、`` `uvm_unpack_enum `` の引数を `VAR` の1つだけにしています。
UVM 2020.3.2 は列挙型を表す `TYPE` も必須にしているので、`VAR` だけの呼び出しはコンパイルできません（グループ L147）。

修正モードでは、[0014](../patches/0014-unpack-enum-type.patch) が `TYPE` を省略できるようにし、使わないようにします。
マクロは、取り出したビットをキャストの要らないストリーミングで `VAR` に入れます。ビットの順序は公式版のキャストと同じです。
`TYPE` や `PACKER` を渡す呼び出しも、これまでどおりコンパイルできます。
`TYPE` の代わりに型演算子は使えません。`VAR` はたいていクラスのプロパティで、型演算子はオブジェクトのプロパティを受け付けないからです。
マクロがなければ公式版の定義がコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_UNPACK_ENUM` を定義すると、期待値と一致しました。
これらのマクロで列挙型をパックまたはアンパックするスイートのほかの3件は、どちらのモードでも同じ出力でした。

[`unpack_enum_controls.sv`](unpack_enum_controls.sv) は、4つの列挙型のプロパティをパックし、別のオブジェクトにアンパックします。3ビットの値、70ビットの4値の値、符号付き `int` の値、列挙にない3ビットの値です。
`-DUNPACK_ENUM_OFFICIAL` を付けてビルドすると、公式版が求めるとおり `TYPE` を渡し、最後の呼び出しではパッカーも渡します。定義なしでビルドすると `VAR` だけを渡します。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| パックとアンパックのビット数 | 112 と 112 |
| 値 | 5、`'h2_0000_0000_0000_0001`、-7、6 |
| 最初の3つの名前 | `SMALL_B`、`WIDE_1`、`INT_1` |

2種類の変異はどちらも出力を変えました。ビットを逆の順序で入れると4つのうち3つの値が変わり（5 は2進数で 101 なので逆でも同じです）、1ビット少なく取り出すと後の値がずれました。

Verilator 5.054 でも、スイートのランナーと同じ警告のオプションで、定義を付けた公式版と定義なしの修正モードのビルドが同じ行を出しました。

0001 から 0017 までの全件比較の結果は [PREDICTOR-NAME](predictor-name.ja.md#全件比較) にあります。

## 限界

- 列挙にない値は、公式版のキャストと同じくそのまま残ります。マクロは値を検査しません。
- グループ L007 の記録マクロは、B.2.3.1 が引数を3つとしているのに、今も4つ目の引数としてレコーダーを渡して `` `uvm_record_attribute `` を呼びます。
  3つで呼ぶと、公式版に合わせて書かれた利用者の定義が壊れます。スイートの4つ目の引数の対照6件はそれを確かめており、今は通っています。
  規格どおりに書いた定義も、使わない4つ目の引数を加えれば公式版でコンパイルできます。これは判断を待つことにしました。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v14$mode" \
    patches/000[1-9]-*.patch patches/001[0-4]-*.patch
done
for run in 2020.3.2:-DUNPACK_ENUM_OFFICIAL 2020.3.2-v14compat:-DUNPACK_ENUM_OFFICIAL \
    2020.3.2-v14fix:-DUNPACK_ENUM_OFFICIAL 2020.3.2-v14fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=unpack_enum_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/unpack_enum_controls.sv | grep '^UT:'
done
```

0001 から 0017 までの全件比較の手順は [PREDICTOR-NAME](predictor-name.ja.md#再現方法) にあります。
