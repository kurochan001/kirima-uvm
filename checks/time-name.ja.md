# M3 CORE TIME-NAME — uvm_time の既定の名前

[English](time-name.md) · [パッチ 0034](../patches/0034-time-default-name.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.6.2.1 は、`uvm_time::new` の引数 name の既定値を `"uvm_time"` としています。
UVM 2020.3.2 は、12.3.9 の typedef の名前である `"uvm_tlm_time"` を使います（グループ L069、L086）。

修正モードでは、[0034](../patches/0034-time-default-name.patch) により既定の名前を `"uvm_time"` にします。名前は `get_name` と、`incr` と `decr` のエラーメッセージに出ます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_TIME_NAME` を定義すると期待値と一致しました。
`uvm_time`、`uvm_tlm_time`、パッケージのレポート関数に触れるスイートのほかのテストは、0001 から 0035 までのビルドでどちらのモードでも同じ結果でした。

[`time_name_controls.sv`](time_name_controls.sv) は、`uvm_time` と `uvm_tlm_time` を名前なしと名前ありで作り、名前のない時間を負の値で減らします。公式版と互換モードのビルドは同じ行を出しました。

| 値 | 公式版 | 修正モード |
|---|---|---|
| 名前なしの `uvm_time` | `uvm_tlm_time` | `uvm_time` |
| 名前なしの `uvm_tlm_time` | `uvm_tlm_time` | `uvm_time` |
| 名前 `named` | `named` | `named` |
| `decr` のエラー | `... variable uvm_tlm_time by a negative value` | `... variable uvm_time by a negative value` |

エラーメッセージの本文は、どちらのモードでも `uvm_tlm_time variable` のままです。公式版の名前に戻す変異では公式版と同じ行になりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0038 までの全件比較の結果は [STREAM-WARN](stream-warn.ja.md#全件比較) にあります。

## 制限

- 名前のない時間の名前を `"uvm_tlm_time"` と比べるコードは、修正モードでは `"uvm_time"` を見ます。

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
  "$KIRIMASIM" --timescale=1ns/1ps --top=time_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/time_name_controls.sv | grep '^UT:'
done
```

0001 から 0038 までの全件比較の手順は [STREAM-WARN](stream-warn.ja.md#再現方法) にあります。
