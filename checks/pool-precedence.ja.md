# M3 CORE POOL-PRECEDENCE — 名前での検索の優先度

[English](pool-precedence.md) · [パッチ 0043](../patches/0043-resource-pool-precedence.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 C.2.4.4.4 によれば、`uvm_resource_pool` の `get_by_name` は一致するリソースのうち優先度（precedence）の最も高いものを返します。C.2.4.5 によれば、名前での検索では優先度の高いものが低いものに勝ちます。
UVM 2020.3.2 は、内部の `sort_by_precedence_q` でリソースを並べ、最初に一致したものを返します。この関数は優先度の低いものを先に並べるので、一致するリソースのうち優先度の最も低いものを返します（グループ L062）。

修正モードでは、[0043](../patches/0043-resource-pool-precedence.patch) により、`sort_by_precedence_q` は規格の `sort_by_precedence` と同じく、優先度の高いものを先に並べ、同じ優先度ではキューの順を保ちます。
`get_by_name` がこの関数の唯一の呼び出し元です。`uvm_resource#(T)::get_by_name` や `uvm_resource_db#(T)::read_by_name` など、`get_by_name` を使うメソッドも合わせて変わります。ライブラリ自身はこれらをリソースがあるかどうかの判定にしか使いません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_POOL_PRECEDENCE` を定義すると期待値と一致しました。
優先度、`get_by_name`、`read_by_name`、リソースデータベース、構成データベースを使うスイートのほかの122件は、0001 から 0043 までのビルドでどちらのモードでも同じ結果でした。

[`pool_precedence_controls.sv`](pool_precedence_controls.sv) は、値が1から5の `knob` という名前のリソースを5つ設定します。
値1、2、3、5は `top.*` から見え、優先度は5、9、9、2です。値4は `other.*` からだけ見え、優先度は20です。公式版と互換モードのビルドは同じ行を出しました。

| `top.leaf` での検索 | 公式版 | 修正モード |
|---|---|---|
| `get_by_name` | 5（優先度が最も低い） | 2（最も高いものの最初） |
| `uvm_resource_db` の `read_by_name` | 5 | 2 |
| `other.leaf` での `get_by_name` | 4 | 4 |
| `get_by_type` | 1（キューの最初） | 1 |
| `lookup_name` の結果の `sort_by_precedence` | 2 3 1 5 | 2 3 1 5 |

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- `get_by_name` や `read_by_name` が優先度の最も低いものを返すことに頼っていたコードは、修正モードでは最も高いものを受け取ります。構成データベースは以前から `get_highest_precedence` で最も高いものを選んでいます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "b43$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-3]-*.patch
done
for lib in 2020.3.2 2020.3.2-b43compat 2020.3.2-b43fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pool_precedence_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/pool_precedence_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
