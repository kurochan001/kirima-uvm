# M3 BUILD L008 — オブジェクトのアクティブなポリシー

[English](active-policy.md) · [パッチ 0011](../patches/0011-active-policy-stack.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.3.14 は、すべての `uvm_object` に、そのオブジェクトに作用しているポリシーのスタックを持たせています。
`push_active_policy` はポリシーを積み、`null` ならエラーを報告します。`pop_active_policy` は先頭を取り除き、`get_active_policy` は先頭を返します。スタックが空なら、どちらも `null` を返します。
16.1.3.1 と 16.1.3.2 は、ポリシーが自分のアクティブなオブジェクトのスタックにオブジェクトを積むときに、そのオブジェクトのスタックに自分を積み、オブジェクトを取り除くときに自分も取り除くとしています。

UVM 2020.3.2 には、この3つのメソッドもスタックもありません。`uvm_policy::push_active_object` の呼び出しは Mantis 6438 を参照してコメントアウトされています。そのため、これらのメソッドを呼ぶコードはコンパイルできません。

修正モードでは、[0011](../patches/0011-active-policy-stack.patch) が `uvm_object` にスタックと3つのメソッドを加え、`push_active_object` と `pop_active_object` がオブジェクトのスタックでもポリシーを積み下ろしします。
そのため、表示、比較、コピー、パック、アンパック、記録のたびに、オブジェクトのスタックでもポリシーが積み下ろしされます。
`null` のエラーは `src/kirima/fix_active_policy.svh` から報告するので、公式版のファイルにメッセージの行は増えません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループ L008 の5件は、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ACTIVE_POLICY` を定義すると、5件すべてが期待値と一致しました。

[`active_policy_controls.sv`](active_policy_controls.sv) は、利用者のオブジェクトのフックで、ポリシーがアクティブだと報告するオブジェクトを記録します。これはどのビルドにもあります。
定義なしでビルドすると、オブジェクトがアクティブだと報告するポリシーも記録し、各操作の後のスタックを確かめ、メソッドを直接呼びます。これには修正モードが必要です。
`-DACTIVE_POLICY_OFFICIAL` を付けてビルドすると、前半だけを記録します。この定義を付けると、公式版、互換モードのビルド、修正モードのビルドは同じ行を出しました。

| 手順 | 定義なしの修正モード |
|---|---|
| オブジェクトのフィールドを持つオブジェクトを表示する | どちらのオブジェクトも、表示されている間はプリンタを見る |
| 表示中のオブジェクトを、その `do_print` の中で別のオブジェクトと比較する | 比較の間は比較器が先頭にあり、比較の後はまたプリンタが先頭になる |
| 比較、パック、アンパック | 各オブジェクトは比較器またはパッカーを見る |
| 各操作の後 | どちらのスタックも空 |
| プリンタと比較器を直接積む | 比較器が先頭 |
| `null` を積む | エラーが1件。比較器が先頭のまま |
| 3回取り除く | 比較器、プリンタ、`null` の順 |

3種類の変異はどれも出力を変えました。`push_active_object` で積まないと、オブジェクトは `null` を見ました。取り除かないと、操作の後もスタックが空になりませんでした。`get_active_policy` がスタックの底を返すと、表示中の比較でプリンタが見えました。

Verilator 5.054 でも、定義を付けた公式版と、定義なしの修正モードのビルドで対照をビルドしました。どちらも kirimasim と同じ行を出しました。

0001 から 0012 までの全件比較の結果は [DECLS](decls.ja.md#全件比較) にあります。

## 限界

- ポリシーがオブジェクトに作用するたびにオブジェクトのスタックも更新するので、修正モードでは時間とメモリが増えます。
- 3つのメソッドのどれかを別のシグネチャですでに宣言している派生クラスは、修正モードではコンパイルできなくなります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "q11$mode" \
    patches/000[1-9]-*.patch patches/001[01]-*.patch
done
for run in 2020.3.2:-DACTIVE_POLICY_OFFICIAL 2020.3.2-q11compat:-DACTIVE_POLICY_OFFICIAL \
    2020.3.2-q11fix:-DACTIVE_POLICY_OFFICIAL 2020.3.2-q11fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=active_policy_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/active_policy_controls.sv | grep '^UT:'
done
```

0001 から 0012 までの全件比較の手順は [DECLS](decls.ja.md#再現方法) にあります。
