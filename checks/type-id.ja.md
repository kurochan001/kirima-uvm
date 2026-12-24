# M3 BUILD TYPE-ID — 4つの抽象クラスのファクトリーのプロキシ

[English](type-id.md) · [パッチ 0016](../patches/0016-abstract-type-ids.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 8.2.2 は、UVM パッケージの中で `uvm_object` から派生するすべてのクラスに、`type_id` という名前のプロキシの宣言を求めています。
抽象クラスでは抽象レジストリで、パラメーターのないクラスではクラス名を付け、パラメーター付きのクラスでは名前を付けません。
UVM 2020.3.2 は `uvm_transaction`、`uvm_report_server`、`uvm_subscriber`、`uvm_sequence` で宣言していないので、`uvm_transaction::type_id` と `uvm_report_server::type_id` は存在せず、`uvm_subscriber #(T)::type_id` と `uvm_sequence #(REQ, RSP)::type_id` は `uvm_component` と `uvm_sequence_base` のものになります（グループ L011）。

修正モードでは、[0016](../patches/0016-abstract-type-ids.patch) が4つのクラスで、`` `uvm_object_abstract_utils `` とその仲間が使う内部のマクロを使って `type_id`、`get_type`、`get_object_type` を宣言します。
`get_type_name` は変えません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件は、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_TYPE_ID` を定義すると、4件とも期待値と一致しました。
これらのクラスの `type_id` や `get_type`、または `get_object_type` を使うスイートのほかの14件は、どちらのモードでも同じ結果でした。

[`type_id_controls.sv`](type_id_controls.sv) は、定義なしでビルドすると4つのクラスの `type_id` を使います。`-DTYPE_ID_OFFICIAL` を付けてビルドすると、同じレジストリの特殊化を直接名指しします。
クラスごとに、レジストリの名前を表示し、派生クラスでレジストリを上書きして、そのレジストリでオブジェクトを作ります。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| レジストリの名前 | `uvm_transaction`、`uvm_report_server`、パラメーター付きの2つは名前なし |
| 上書きの後に各レジストリで作る | 派生クラスのオブジェクト |

2種類の変異はどちらも出力を変えました。パラメーターのない2つのクラスのレジストリを `uvm_object` と名付けると、名前が変わり、トランザクションの作成が致命的エラーで止まりました。`uvm_subscriber` のレジストリに名前を付けると、その名前が変わりました。

Verilator 5.054 でも、定義を付けた公式版と定義なしの修正モードのビルドが同じ行を出しました。

0001 から 0017 までの全件比較の結果は [PREDICTOR-NAME](predictor-name.ja.md#全件比較) にあります。

## 限界

- 4つのどれかから派生し、自分の登録マクロを持たないクラスは、`type_id`、`get_type`、`get_object_type` をそのクラスから受け継ぐようになります。
  そのとき `get_object_type` は、型名で見つけたプロキシではなく、上のクラスの抽象プロキシを返します。
  たとえば修正モードの `uvm_default_report_server::get_type()` は `uvm_report_server` のプロキシを返します。公式版では `NOTYPID` を報告して `null` を返します。`uvm_default_report_server` は、どちらのモードでも自分の登録を持ちません。
- 修正モードは、4つのクラスと、パラメーター付きの2つのクラスの各特殊化を、シミュレーションの開始時に登録します。
  kirimasim ではこれで後に作られるオブジェクトの乱数の値が変わり、どちらのモードでも失敗する MAM の3件が、別の値で失敗するようになりました（[全件比較](predictor-name.ja.md#全件比較)）。互換モードには影響しません。
- ほかのライブラリのクラスにも `type_id` がないものがあるかもしれません。修正したのは、スイートが試す4つだけです。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "y16$mode" \
    patches/000[1-9]-*.patch patches/001[0-6]-*.patch
done
for run in 2020.3.2:-DTYPE_ID_OFFICIAL 2020.3.2-y16compat:-DTYPE_ID_OFFICIAL \
    2020.3.2-y16fix:-DTYPE_ID_OFFICIAL 2020.3.2-y16fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=type_id_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/type_id_controls.sv | grep '^UT:'
done
```

0001 から 0017 までの全件比較の手順は [PREDICTOR-NAME](predictor-name.ja.md#再現方法) にあります。
