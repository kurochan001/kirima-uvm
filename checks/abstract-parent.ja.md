# M3 CORE ABSTRACT-PARENT — 親のない抽象コンポーネント

[English](abstract-parent.md) · [パッチ 0047](../patches/0047-abstract-component-null-parent.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 8.2.5.1.2 によれば、`uvm_abstract_component_registry` の `create_component` は、抽象クラスは作れないので、エラーを出して null を返します。
UVM 2020.3.2 はこのエラーのメッセージに親の完全な名前を入れるので、親が null だと、エラーを出す前に null のハンドルで止まります（グループ L075）。

修正モードでは、[0047](../patches/0047-abstract-component-null-parent.patch) により、`uvm_registry_common` のメッセージと同じく、null の親をメッセージで `null` と表します。
これでメソッドはエラーを出して null を返します。親があるときのメッセージは変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは null のハンドルで止まり、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ABSTRACT_PARENT` を定義すると期待値と一致しました。
抽象レジストリを使うか、ファクトリーでコンポーネントを作るスイートのほかの263件は、0001 から 0047 までのビルドでどちらのモードでも同じ結果でした。

[`abstract_parent_controls.sv`](abstract_parent_controls.sv) は、オーバーライドのないファクトリーに、レジストリを通して抽象コンポーネントを作らせます。最初は親を付け、次は親なしで頼みます。
公式版と互換モードのビルドは同じ行を出しました。

| 要求 | 公式版 | 修正モード |
|---|---|---|
| 親 `holder` あり | エラー1件、null、コンストラクターは動かない、メッセージに `parent holder` | 同じ |
| 親なし | `uvm_registry.svh` の 327 行目で null のハンドルで止まる | エラー1件、null、コンストラクターは動かない、メッセージに `parent null` |

修正モードのマクロの条件を逆にすると、最初の要求で親を `null` と表し、2つ目の要求で null のハンドルで止まりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。
公式版では Verilator も2つ目の要求で null ポインターで止まりました。示す行は、`` `uvm_error `` の呼び出しが終わる 330 行目です。

0001 から 0051 までの全件比較の結果は [PHASE-WAIT](phase-wait.ja.md#全件比較) にあります。

## 制限

- メッセージでは、`null` という名前の親と親なしを区別できません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "g47$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-g47compat 2020.3.2-g47fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=abstract_parent_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/abstract_parent_controls.sv | grep '^UT:'
done
```

0001 から 0051 までの全件比較の手順は [PHASE-WAIT](phase-wait.ja.md#再現方法) にあります。
