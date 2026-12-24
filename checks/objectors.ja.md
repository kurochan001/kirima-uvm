# M3 CORE OBJECTORS — 取り下げ後の異議を出しているオブジェクトの一覧

[English](objectors.md) · [パッチ 0032](../patches/0032-objection-objectors-held.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.5.1.5.1 によれば、`uvm_objection::get_objectors` は、異議を出してまだ取り下げていないオブジェクトを返します。
UVM 2020.3.2 は、発生元の数の表に項目があるオブジェクトをすべて並べます。0まで取り下げても、排出時間と `all_dropped` のコールバックを待つバックグラウンドの処理が項目を消すまでは、項目が0のまま残ります。それまでの間、異議をすべて取り下げたオブジェクトも並びます（グループ L081）。

修正モードでは、[0032](../patches/0032-objection-objectors-held.patch) により、発生元の数が0より大きいオブジェクトだけを並べます。バックグラウンドの処理が項目を消した後は、結果はこれまでと同じです。
ライブラリがこの一覧を使うのは、フェーズのタイムアウト時のトレースだけです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは取り下げたオブジェクトが並ぶので失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_OBJECTORS` を定義すると期待値と一致しました。
異議に触れるスイートのほかの785件は、0001 から 0032 までのビルドでどちらのモードでも同じ結果でした。

[`objectors_controls.sv`](objectors_controls.sv) は、3つのオブジェクトで異議を出し（`b` は2回）、1つずつ取り下げ、`a` でもう一度出して、`get_objectors` が並べる名前を並べ替えて表示します。`run_test` を呼ばないので、バックグラウンドの処理は動きません。
公式版では修正を再現できないので、対照に定義はありません。公式版と互換モードのビルドは同じ行を出しました。修正モードのビルドは最初の取り下げの後から異なりました。

| 操作の後 | 公式版 | 修正モード |
|---|---|---|
| `a`、`b` を2回、`c` で出す | `a b c` | `a b c` |
| `a` を取り下げる | `a b c` | `b c` |
| `b` を1回取り下げる | `a b c` | `b c` |
| `b` をもう1回取り下げる | `a b c` | `c` |
| `a` でもう一度出す | `a b c` | `a c` |

合計の数はどのビルドでも同じでした。1より大きい数だけを並べる変異では、最初から `a` と `c` が抜けました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0033 までの全件比較の結果は [HEARTBEAT](heartbeat.ja.md#全件比較) にあります。

## 制限

- 取り下げの直後に `get_objectors` を読み、排出が終わるまで取り下げたオブジェクトが並ぶことを前提にしたコードでは、修正モードでそのオブジェクトが抜けます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "q32$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-q32compat 2020.3.2-q32fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=objectors_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/objectors_controls.sv | grep '^UT:'
done
```

0001 から 0033 までの全件比較の手順は [HEARTBEAT](heartbeat.ja.md#再現方法) にあります。
