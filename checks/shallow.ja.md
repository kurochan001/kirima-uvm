# M3 RECORD SHALLOW — 浅い再帰の方針

[English](shallow.md) · [パッチ 0027](../patches/0027-policy-shallow-recursion.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 F.2.1.6 によれば、`UVM_SHALLOW` の操作は対象のオブジェクトのオブジェクト型のフィールドに入らず、参照として扱います。16.2.5.9、16.3.4.1、16.4.2.1、16.6.3 も、印刷、比較、記録、コピーについて同じことを述べています。
UVM 2020.3.2 はこの4つの方針で `UVM_REFERENCE` しか確かめないので、`UVM_SHALLOW` は `UVM_DEEP` と同じように再帰します。
浅い印刷が子に入り（グループ L105）、値は等しいが別々の子を持つ2つのオブジェクトの浅い比較が一致し（L096）、浅いコピーで対象に新しい子ができます（L099）。

修正モードでは、[0027](../patches/0027-policy-shallow-recursion.patch) が、方針ごとの有効なオブジェクトのスタックと並べて、各オブジェクトに入ったときの再帰の方針が `UVM_SHALLOW` だったかを記録します。
方針が `UVM_SHALLOW` で、有効なオブジェクトにその方針で入っていたとき、オブジェクト型のフィールドは `UVM_REFERENCE` と同じように扱われます。

- `print_object` は参照として印刷します。
- `compare_object` はハンドルを比べます。
- レコーダーはインスタンス ID を記録し、中には入りません。
- `` `uvm_copy_object `` はハンドルを代入します。

B.2.1 によれば、フィールドマクロのフラグの再帰の方針はそのフィールドに適用されます。
ほかの方針を指定するフラグはこれまでどおり適用されます。浅い操作の下の `UVM_DEEP` のフィールドには深く入り、深い操作の下の `UVM_SHALLOW` のフィールドには、そのオブジェクト型のフィールドを参照として扱いながら入ります。
有効な方針と同じフラグは、公式版の印刷と記録のマクロと同じく何も変えないので、浅い操作の下の `UVM_SHALLOW` のフィールドは参照になります。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。
同じファイルを変える [0011](active-policy.ja.md)、[0018](root-name.ja.md)、[0019](radix-enabled.ja.md)、[0020](copier-name.ja.md)、[0022](show-max.ja.md)、[0023](max-depth.ja.md) の後に適用します。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗します。浅い印刷が3つのオブジェクトすべてに入り、浅い比較が一致し、浅いコピーが自分の子を持つからです。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_SHALLOW` を定義すると、期待値と一致しました。

[`shallow_controls.sv`](shallow_controls.sv) は、既定のフラグ、`UVM_DEEP`、`UVM_SHALLOW` の3つのオブジェクト型のフィールドを持ち、それぞれに子がある木を作ります。
その木を `UVM_DEEP`、`UVM_SHALLOW`、`UVM_DEFAULT_POLICY` で印刷、比較、コピー、記録します。
公式版では修正を再現できないので、対照に定義はありません。公式版と互換モードのビルドは同じ行を出しました。修正モードのビルドでは、どの行も次のように変わりました。
印刷、比較、記録の数字は、root、child、child.child、deep、deep.child、flat、flat.child のユーザーフックが呼ばれたかを表します。コピーの数字は、コピーが child、child.child、deep、deep.child、flat、flat.child をコピー元と共有するかを表します。

| 操作 | 方針 | 公式版 | 修正モード |
|---|---|---|---|
| 印刷 | 深い、または既定 | `1111111` | `1111110` |
| 印刷 | 浅い | `1111111` | `1001100` |
| 比較 | 深い、または既定 | equal 1、result 0、`1111111` | equal 0、result 1、`1111110` |
| 比較 | 浅い | equal 1、result 0、`1111111` | equal 0、result 2、`1001100` |
| コピー | 深い、または既定 | `000000` | `000001` |
| コピー | 浅い | `000000` | `110011` |
| 記録 | 深い、または既定 | `1111111` | `1111110` |
| 記録 | 浅い | `1111111` | `1001100` |

どの操作の後も、有効なオブジェクトの深さは0でした。
3種類の変異はどれも出力を変えました。浅い記録を一切残さないと公式版の結果に戻りました。浅いコピーの下の `UVM_SHALLOW` のフィールドを共有せずにコピーすると `110001` になりました。記録するオブジェクトの親ではなくそのオブジェクト自身を確かめると、浅い方針では何も記録されず、ほかの方針では flat が抜けました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0028 までの全件比較の結果は [LINK-FREED](link-freed.ja.md#全件比較) にあります。

## 制限

- 修正モードでは、`UVM_SHALLOW` で宣言したフィールドを浅くコピー、比較、印刷、記録します。公式版では深く扱います。そのようなフィールドの深いコピーを前提にしたコードでは、オブジェクト型のフィールドが共有されます。
- `do_copy` から直接呼んだ `uvm_copier::copy_object` は、呼び出し側のハンドルに代入できないので、これまでどおりオブジェクトをコピーします。フィールドマクロと `` `uvm_copy_object `` はハンドルを共有します。
- ライブラリの `flush` で `uvm_policy::flush` まで届くのはパッカーだけで、その記録は浅くなることがありません。パッチは記録を有効なオブジェクトと揃えておくため、そこでも記録を消します。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "k27$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-k27compat 2020.3.2-k27fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=shallow_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/shallow_controls.sv | grep '^UT:'
done
```

0001 から 0028 までの全件比較の手順は [LINK-FREED](link-freed.ja.md#再現方法) にあります。
