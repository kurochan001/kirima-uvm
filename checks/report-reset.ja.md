# M3 CORE REPORT-RESET — 重大度と ID の組の設定のリセット

[English](report-reset.md) · [パッチ 0031](../patches/0031-report-handler-reset-pairs.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 6.3.8.3 によれば、`reset_report_handler` はレポートハンドラーを既定の設定に戻し、6.3.7 の上書き設定メソッドで加えた変更をすべて消します。これには、重大度と ID の組の詳細度、アクション、ファイル、重大度の上書きが含まれます。
UVM 2020.3.2 の `uvm_report_handler::initialize` は、ID と重大度の上書きの表を作り直し、重大度のアクションとファイルを設定し直します。重大度と ID の組の4つの表は残すので、リセットしても組の設定が残ります（グループ L032 と L072、3件）。

修正モードでは、[0031](../patches/0031-report-handler-reset-pairs.patch) により、`initialize` がその4つの表も空にします。
ハンドラーは作られるときに `initialize` を呼びますが、そのとき表はもともと空です。`reset_report_handler` も `initialize` を呼びます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_REPORT_RESET` を定義すると、2件が期待値と一致しました。
残る L032 の1件も期待どおりの行を出しましたが、このテストはリセットの後に出すエラーを期待しているのに、スイートの `coverage/uvm_reports.json` がそのエラーを宣言していません。そのためランナーは出力の違いではなく `undeclared UVM_ERROR` として失敗にします。
レポートハンドラーか重大度と ID の設定を使うスイートのほかの45件は、0001 から 0031 までのビルドでどちらのモードでも同じ結果でした。

[`report_reset_controls.sv`](report_reset_controls.sv) は、レポートオブジェクトに、重大度と ID の組の詳細度、アクション、ファイル、重大度の上書きと、ID だけの詳細度を設定します。
`reset_report_handler` の前と後に、それらの設定と、上書きした組のエラーをキャッチャーがどの重大度で受け取るかを表示します。
公式版では修正を再現できないので、対照に定義はありません。公式版と互換モードのビルドは同じ行を出しました。
リセットの前はどのビルドも設定を表示しました。リセットの後は、どのビルドも ID の詳細度を既定に戻しました。組の設定を既定に戻したのは修正モードのビルドだけでした。

| リセットの後 | 公式版 | 修正モード |
|---|---|---|
| 組の詳細度 | 500 | 200 |
| 組のアクション | 0 | 1（`UVM_DISPLAY`） |
| 組のファイルが設定したファイルか | 1 | 0 |
| 組のエラーを受け取る重大度 | `UVM_INFO` | `UVM_ERROR` |
| ID の詳細度 | 200 | 200 |

2種類の変異はどちらも出力を変えました。重大度の上書きを残すとエラーが `UVM_INFO` のままになり、アクションを残すとアクションが0のままになりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0033 までの全件比較の結果は [HEARTBEAT](heartbeat.ja.md#全件比較) にあります。

## 制限

- 重大度と ID の組を設定してからハンドラーをリセットし、組の設定が残ることを前提にしたコードでは、修正モードで設定が消えます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p31$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-1]-*.patch
done
for lib in 2020.3.2 2020.3.2-p31compat 2020.3.2-p31fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=report_reset_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/report_reset_controls.sv | grep '^UT:'
done
```

0001 から 0033 までの全件比較の手順は [HEARTBEAT](heartbeat.ja.md#再現方法) にあります。
