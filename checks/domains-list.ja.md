# M3 CORE DOMAINS-LIST — ドメインの一覧

[English](domains-list.md) · [パッチ 0045](../patches/0045-domains-list-builtin.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 9.4.2.2 によれば、`uvm_domain::get_domains` の一覧には、共通のフェーズを含む `common` と、実行時のフェーズを含む `uvm` が常にあります。
UVM 2020.3.2 はそれまでに作られたドメインを写すだけなので、共通のドメインが初めて要求される前（`run_test` が要求します）は、一覧にこれらがありません（グループ L076）。

修正モードでは、[0045](../patches/0045-domains-list-builtin.patch) により、`get_domains` は最初に `get_common_domain` を呼びます。
このメソッドは `run_test` と同じく `common` と `uvm` のドメインを一度だけ作り、その後は既存のものを返します。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_DOMAINS_LIST` を定義すると期待値と一致しました。
ドメインを使うスイートのほかの21件は、0001 から 0045 までのビルドでどちらのモードでも同じ結果でした。

[`domains_list_controls.sv`](domains_list_controls.sv) は、共通のドメインが要求される前、ドメインを1つ作った後、`get_common_domain` を呼んだ後にドメインを一覧にします。
次に、一覧の項目が `get_common_domain` と `get_uvm_domain` の返すドメインと同じか確かめます。公式版と互換モードのビルドは同じ行を出しました。

| 一覧 | 公式版 | 修正モード |
|---|---|---|
| 最初 | 項目なし | `common`、`uvm` |
| ドメインを作った後 | `custom_domain`、`uvm` | `common`、`custom_domain`、`uvm` |
| `get_common_domain` の後 | `common`、`custom_domain`、`uvm` | 同じ |
| 項目が取得関数のドメインと同じ | はい | はい |

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- 修正モードでは、最初の `get_domains` の呼び出しが、最初の `get_common_domain` と同じく共通のフェーズと UVM のスケジュールを作ります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "d45$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-d45compat 2020.3.2-d45fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=domains_list_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/domains_list_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
