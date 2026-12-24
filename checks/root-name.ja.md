# M3 RECORD ROOT-NAME — 最初に印刷するオブジェクトの完全な名前

[English](root-name.md) · [パッチ 0018](../patches/0018-printer-root-name.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.2.5.8 によれば、プリンターの `get_root_enabled` は `set_root_enabled` が呼ばれるまで1を返します。したがって `print` と `sprint` は、最初のオブジェクトを `get_full_name` で名付けます。
UVM 2020.3.2 は0から始め、`get_name` で名付けます（グループ L106）。

修正モードでは、[0018](../patches/0018-printer-root-name.patch) がこの設定を1から始めます。
コンポーネントとシーケンスアイテム以外のオブジェクトは完全な名前と末端の名前が同じなので、印刷される名前が変わるのはコンポーネントと、シーケンサー上で動くシーケンスアイテムだけです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは設定が0から始まり、最初のオブジェクトが末端の名前で印刷されるので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ROOT_NAME` を定義すると、期待値と一致しました。オブジェクトを印刷するスイートのほかの25件は、どちらのモードでも同じ結果でした。

[`root_name_controls.sv`](root_name_controls.sv) は、オブジェクト、コンポーネント、シーケンサーを持つシーケンスアイテムを、それぞれ最初のオブジェクトとして行形式のプリンターで印刷します。
`-DROOT_NAME_OFFICIAL` を付けてビルドすると、先に `set_root_enabled(1)` を呼びます。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 印刷したオブジェクト | 名前 |
|---|---|
| `plain` という名前のオブジェクト | `plain` |
| `top` の下のコンポーネント `child` | `top.child` |
| シーケンサー `top.seqr` 上のシーケンス `seq` のアイテム `routed` | `top.seqr.seq.routed` |
| `set_root_enabled(0)` の後の同じアイテム | `routed` |

定義なしの公式版は `child` と `routed` を印刷します。これが修正モードで置き換わる名前です。
修正モードで公式版の既定値0を残す変異は、同じ末端の名前と `root enabled 0` を出しました。

Verilator 5.054 も kirimasim と同じ行を出しました。定義を付けた公式版と定義なしの修正モードのビルドは完全な名前を、定義なしの公式版は末端の名前を出しました。

0001 から 0020 までの全件比較の結果は [COPIER-NAME](copier-name.ja.md#全件比較) にあります。

## 限界

- 既定のプリンターでコンポーネントやシーケンスアイテムを印刷するログは、修正モードで変わります。これまでの名前にするには、そのプリンターか `uvm_printer::get_default()` で `set_root_enabled(0)` を呼びます。
- RECORD グループのほかのテストは、`flush` がプリンターなどのポリシーの設定を既定値に戻すことを求めます。
  公式版は、`sprint` が最上位の印刷のたびに `flush` を呼ぶので、この設定のような値が失われるとして意図的に外しています。これらのテストは判断に回しました（[作業一覧](../TODO.ja.md#項目別の確認内容)）。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "a18$mode" \
    patches/000[1-9]-*.patch patches/001[0-8]-*.patch
done
for run in 2020.3.2:-DROOT_NAME_OFFICIAL 2020.3.2-a18compat:-DROOT_NAME_OFFICIAL \
    2020.3.2-a18fix:-DROOT_NAME_OFFICIAL 2020.3.2-a18fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=root_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/root_name_controls.sv | grep '^UT:'
done
```

0001 から 0020 までの全件比較の手順は [COPIER-NAME](copier-name.ja.md#再現方法) にあります。
