# M3 RECORD RADIX-ENABLED — 基数の文字列を付けずに値を印刷する

[English](radix-enabled.md) · [パッチ 0019](../patches/0019-printer-radix-enabled.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.2.5.5 によれば、プリンターの `print_field` と `print_field_int` が値の前に `'h` などの基数の文字列を付けるのは、`get_radix_enabled` が1を返すときだけです。
UVM 2020.3.2 は設定にかかわらず付けるので、`set_radix_enabled(0)` はこれらのメソッドに効きません（グループ L104）。

修正モードでは、[0019](../patches/0019-printer-radix-enabled.patch) が設定が0のときに空の基数の文字列を渡します。既定の設定1では出力は変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。
同じファイルを変える [0018](root-name.ja.md) の後に適用します。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは `set_radix_enabled(0)` の後も値に基数の文字列が残るので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_RADIX_ENABLED` を定義すると、期待値と一致しました。
[ROOT-NAME](root-name.ja.md) のテストを除き、オブジェクトやフィールドを印刷するスイートのほかの31件は、0001 から 0019 までのビルドでどちらのモードでも同じ結果でした。

[`radix_enabled_controls.sv`](radix_enabled_controls.sv) は、16進、2進、10進の値、72ビットの値、既定の基数の値を行形式のプリンターで印刷します。既定の設定、基数の文字列なし、再び基数の文字列ありの順です。
定義なしでビルドすると `set_radix_enabled` を使い、`-DRADIX_ENABLED_OFFICIAL` を付けると代わりに各基数の文字列を `""` にしてから元に戻します。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 印刷された値 |
|---|---|
| 既定 | `'h2a`、`'b101`、`'d42`、`'h123456789abcdef012`、`'h2a` |
| 基数の文字列なし | `2a`、`101`、`42`、`123456789abcdef012`、`2a` |
| 再び基数の文字列あり | 既定と同じ |

定義なしの公式版は、2番目の手順でも基数の文字列を付けます。

2種類の変異はどちらも出力を変えました。条件の2つの分岐を入れ替えると、既定と最後の手順で基数の文字列がなくなり、2番目の手順で付きました。常に基数の文字列を渡すと、2番目の手順でも付きました。

Verilator 5.054 も kirimasim と同じ行を出しました。定義を付けた公式版と定義なしの修正モードのビルドは2番目の手順で基数の文字列を付けず、定義なしの公式版は付けました。

0001 から 0020 までの全件比較の結果は [COPIER-NAME](copier-name.ja.md#全件比較) にあります。

## 限界

- この設定を使うのは `print_field` と `print_field_int` だけです。公式版には UVM 1.2 向けの古い補助関数もあり、そちらは前から設定を確かめています。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "b19$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch
done
for run in 2020.3.2:-DRADIX_ENABLED_OFFICIAL 2020.3.2-b19compat:-DRADIX_ENABLED_OFFICIAL \
    2020.3.2-b19fix:-DRADIX_ENABLED_OFFICIAL 2020.3.2-b19fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=radix_enabled_controls "+incdir+$src" \
    -DUVM_NO_DPI "${run#*:}" "$src/uvm_pkg.sv" checks/radix_enabled_controls.sv |
    grep '^UT:'
done
```

0001 から 0020 までの全件比較の手順は [COPIER-NAME](copier-name.ja.md#再現方法) にあります。
