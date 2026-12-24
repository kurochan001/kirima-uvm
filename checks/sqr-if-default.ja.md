# M3 BUILD SQR-IF-DEFAULT — `uvm_sqr_if_base` の既定のアイテム型

[English](sqr-if-default.md) · [パッチ 0015](../patches/0015-sequencer-interface-default.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 15.2.1.1 は `uvm_sqr_if_base #(type T1 = uvm_sequence_item, T2 = T1)` と宣言し、2つの型がどちらも `uvm_sequence_item` から派生することを求めています。
UVM 2020.3.2 は `T1 = uvm_object` と宣言しているので、パラメーターなしの `uvm_sqr_if_base` はシーケンスアイテムのインターフェースと別の型になり、そこから派生したクラスをそのインターフェースとして使えません（グループ L093）。

修正モードでは、[0015](../patches/0015-sequencer-interface-default.patch) が既定値を `uvm_sequence_item` にします。
`T1` を渡す宣言には影響しません。公式版の宣言はどれも `T1` を渡しています。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_SQR_IF_DEFAULT` を定義すると、期待値と一致しました。
`uvm_sqr_if_base` を名指しするスイートのほかの11件は、どちらのモードでも同じ出力でした。そのうち `wait_for_sequences` を扱う1件は、公式版でも失敗します。

[`sqr_if_default_controls.sv`](sqr_if_default_controls.sv) は、パラメーターなしの `uvm_sqr_if_base` からプロバイダーを派生させ、`uvm_sqr_if_base #(uvm_sequence_item, uvm_sequence_item)` として見て、その見方でアイテムを1つ取り出します。
`-DSQR_IF_OFFICIAL` を付けてビルドすると、`T1` に `uvm_sequence_item` を渡します。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| インターフェースの型 | `uvm_sqr_if_base#(uvm_sequence_item,uvm_sequence_item)` |
| プロバイダーをアイテムのインターフェースとして見る | 成功し、アイテムが1つある |
| アイテムを取り出す | 入れたアイテムで、残りはない |

公式版の既定値のまま定義なしでビルドすると、対照はコンパイルできません。`get_next_item` のアイテムの引数が `uvm_object` と異なり、プロバイダーをアイテムのインターフェースとして見られないからです。

Verilator 5.054 でも、定義を付けた公式版と定義なしの修正モードのビルドが同じ行を出しました。型名は Verilator 独自の形で、クラス名の前に `class` が付きます。

0001 から 0017 までの全件比較の結果は [PREDICTOR-NAME](predictor-name.ja.md#全件比較) にあります。

## 限界

- パラメーターなしの `uvm_sqr_if_base` をシーケンスアイテムでないアイテムに使っていたコードは、修正モードではコンパイルできなくなります。規格はそのようなアイテムを認めていません。
- グループ L088 のテストは、12.2.3.3 の宣言どおり双方向のポートの `RSP` の既定値が `int` であることを求め、さらにその節の要約のとおりスレーブのポートが `uvm_port_base #(uvm_tlm_if_base #(REQ, RSP))` から派生することも求めます。
  公式版のスレーブのポートは、スレーブが応答を送って要求を受け取るので `uvm_tlm_if_base #(RSP, REQ)` を使います。
  既定値を変えるだけではテストに通らず、`REQ` だけを渡す宣言を壊すので、このグループはこの節の読み方の判断に回しました。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "x15$mode" \
    patches/000[1-9]-*.patch patches/001[0-5]-*.patch
done
for run in 2020.3.2:-DSQR_IF_OFFICIAL 2020.3.2-x15compat:-DSQR_IF_OFFICIAL \
    2020.3.2-x15fix:-DSQR_IF_OFFICIAL 2020.3.2-x15fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=sqr_if_default_controls "+incdir+$src" \
    -DUVM_NO_DPI "${run#*:}" "$src/uvm_pkg.sv" checks/sqr_if_default_controls.sv |
    grep '^UT:'
done
```

0001 から 0017 までの全件比較の手順は [PREDICTOR-NAME](predictor-name.ja.md#再現方法) にあります。
