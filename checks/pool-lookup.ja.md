# M3 CORE POOL-LOOKUP — リソースプールの検索

[English](pool-lookup.md) · [パッチ 0040](../patches/0040-resource-pool-lookups.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 C.2.4.4.1、C.2.4.4.5、C.2.4.4.7、C.2.4.4.8 は、`uvm_resource_pool` の `lookup_name`、`lookup_type`、`lookup_regex`、`lookup_scope` を virtual として宣言しています。
UVM 2020.3.2 はこれらを `virtual` なしで宣言しているので、派生したプールのオーバーライドは `uvm_resource_pool` のハンドルからは呼ばれません（グループ L150）。

C.2.4.4.1 によれば、`rpterr` が1で一致するリソースがないとき、`lookup_name` は警告を出します。
UVM 2020.3.2 は、名前が不明なときに情報を出すスペルチェックを実行するだけです。名前は既知でもスコープや型が一致しないときは何も出しません（グループ L149）。

修正モードでは、[0040](../patches/0040-resource-pool-lookups.patch) により4つの検索を virtual にします。
`lookup_name` は、`rpterr` が1で、空でない名前に一致するリソースがないとき、`UVM/RSRC/NO_MATCH` を警告として出します。
ライブラリは `rpterr` 0 で `lookup_name` を呼ぶので、ライブラリ自身の検索で新たなレポートは出ません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_POOL_LOOKUP` を定義すると期待値と一致しました。
リソースプールやその検索を使うスイートのほかの42件は、修正モードの [PORT-BASE](port-base.ja.md) の L071 の1件を除き、0001 から 0040 までのビルドでどちらのモードでも同じ結果でした。

[`pool_lookup_controls.sv`](pool_lookup_controls.sv) は、派生したプールの4つの検索を `uvm_resource_pool` のハンドルから呼びます。
次に、リソースが1つのプールで `lookup_name` を呼び、呼び出しごとに警告とスペルチェックの情報を数えます。公式版と互換モードのビルドは同じ行を出しました。

| 呼び出し | 公式版 | 修正モード |
|---|---|---|
| 基底のハンドルからの4つの検索 | オーバーライドは呼ばれない | 4つとも呼ばれる |
| 名前とスコープが一致 | 1件見つかり、レポートなし | 同じ |
| 不明な名前、`rpterr` 1 | スペルチェックの情報 | 警告とスペルチェックの情報 |
| 不明な名前、`rpterr` 0 | レポートなし | レポートなし |
| 既知の名前、別のスコープ、`rpterr` 1 | レポートなし | 警告 |
| 既知の名前、別のスコープ、`rpterr` 0 | レポートなし | レポートなし |
| 空の名前、`rpterr` 1 | レポートなし | レポートなし |

`virtual` を外す変異ではオーバーライドが呼ばれず、`rpterr` を無視する変異では2つの静かな呼び出しでも警告が出ました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- 検索のシグネチャが異なる派生プールは、メソッドが virtual なメソッドのオーバーライドになるので、修正モードではコンパイルできません。
- `get_by_name` は引き続きスペルチェックだけを出します。C.2.4.4.4 は `rpterr` がエラーを報告するかどうかを決めるとしか書いておらず、これで失敗するスイートのテストもありません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "y40$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/0040-*.patch
done
for lib in 2020.3.2 2020.3.2-y40compat 2020.3.2-y40fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pool_lookup_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/pool_lookup_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
