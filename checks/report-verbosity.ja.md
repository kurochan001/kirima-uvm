# M3 CORE REPORT-VERBOSITY — パッケージのレポート関数の既定の冗長度

[English](report-verbosity.md) · [パッチ 0035](../patches/0035-global-report-verbosity.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 F.3.2.3 は、パッケージ関数 `uvm_report` の警告、エラー、致命的エラーと、パッケージ関数 `uvm_report_warning` の既定の冗長度を `UVM_NONE` としています。情報は `UVM_MEDIUM` です。
UVM 2020.3.2 は、`uvm_report` のエラーを `UVM_LOW`、警告を `UVM_MEDIUM` にし、`uvm_report_warning` を `UVM_MEDIUM` にしています（グループ L158、L159）。`uvm_report_object` のメソッドは、すでに標準の既定値を使っています。

修正モードでは、[0035](../patches/0035-global-report-verbosity.patch) により標準の既定値を使います。
冗長度で絞り込まれるのは情報だけなので、違いはキャッチャーとレポートサーバーが見るレポートメッセージの冗長度にだけ出ます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

`uvm_report_warning` などの補助関数を呼ぶ L159 のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_REPORT_VERBOSITY` を定義すると期待値と一致しました。
`uvm_time`、`uvm_tlm_time`、パッケージのレポート関数に触れるスイートのほかのテストは、0001 から 0035 までのビルドでどちらのモードでも同じ結果でした。

L158 のテストは kirimasim では引き続き失敗します。`uvm_report` の既定値は引数 `severity` によって決まりますが、kirimasim はその既定値を前の呼び出しの severity で評価します。
テストは各 severity で `uvm_report` を1回ずつ呼ぶので、警告には直前の情報の既定値が付きます。
Verilator 5.054 では、同じテストが公式版では失敗し、修正モードのビルドでは期待値と一致しました。

[`report_verbosity_controls.sv`](report_verbosity_controls.sv) は、ルートの冗長度を `UVM_DEBUG` にして、冗長度を渡さずに呼んだ各パッケージ関数についてレポートキャッチャーが見る冗長度を表示します。
kirimasim が正しい severity を使うよう、`uvm_report` は各 severity で2回呼び、2回目を表示します。
その後ルートの冗長度を `UVM_NONE` にして、絞り込まれなかったレポートを数えます。公式版と互換モードのビルドは同じ行を出しました。

| 呼び出し | 公式版 | 修正モード |
|---|---|---|
| `uvm_report` の情報 | 200 | 200 |
| `uvm_report` の警告 | 200 | 0 |
| `uvm_report` のエラー | 100 | 0 |
| `uvm_report` の致命的エラー | 0 | 0 |
| `uvm_report_info` | 200 | 200 |
| `uvm_report_warning` | 200 | 0 |
| `uvm_report_error` と `uvm_report_fatal` | 0 | 0 |

`UVM_NONE` では、どちらのビルドも情報を絞り込み、警告とエラーを表示しました。`uvm_report` の警告を `UVM_MEDIUM` にする変異では、警告の行だけが変わりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0038 までの全件比較の結果は [STREAM-WARN](stream-warn.ja.md#全件比較) にあります。

## 制限

- kirimasim では、冗長度を渡さない `uvm_report` の呼び出しに、前の呼び出しの severity の既定値が付きます。ライブラリでは、既定値の書き方を変えない限り直せません。
- これらの関数が出す警告とエラーの冗長度を読むキャッチャーやレポートサーバーは、修正モードでは `UVM_NONE` を見ます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "t35$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-t35compat 2020.3.2-t35fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=report_verbosity_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/report_verbosity_controls.sv | grep '^UT:'
done
```

0001 から 0038 までの全件比較の手順は [STREAM-WARN](stream-warn.ja.md#再現方法) にあります。
