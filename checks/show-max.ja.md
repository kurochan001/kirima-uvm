# M3 RECORD SHOW-MAX — 不一致のメッセージの上限0

[English](show-max.md) · [パッチ 0022](../patches/0022-comparer-zero-message-limit.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.3.5.1 は `show_max` を1回の比較での不一致のメッセージの最大数とし、16.3.3.7 によれば `print_msg` は件数が上限より小さいときだけメッセージを出します。したがって上限0ではメッセージは出ません。
UVM 2020.3.2 は0を上限なしとして扱い、すべてのメッセージを出します（グループ L098）。

修正モードでは、[0022](../patches/0022-comparer-zero-message-limit.patch) が上限0のときフィールドの不一致のメッセージを出しません。
比較の最後のまとめは、上限に達したほかの場合と同じく表示した件数を `(0 shown)` と報告します。
比較の結果、`get_miscompares`、0より大きい上限は変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは上限0でも比較器が3件の不一致を報告するので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_SHOW_MAX` を定義すると、期待値と一致しました。
[COPIER-NAME](copier-name.ja.md) のテストを除き、オブジェクトを比較するスイートのほかの82件は、上限を0にするほかの11件を含め、0001 から 0022 までのビルドでどちらのモードでも同じ結果でした。

[`show_max_controls.sv`](show_max_controls.sv) は、3つのフィールドが異なる2つのオブジェクトを上限0、1、2、5で比較し、フィールドの不一致のメッセージの数とまとめを表示します。
公式版にはメッセージを出さない設定がないので、この対照には定義がありません。異なるのは上限0の行だけのはずです。

| 上限 | 公式版と互換モード | 修正モード |
|---|---|---|
| 0 | メッセージ3件、`3 Miscompare(s) for object x` | メッセージ0件、`3 Miscompare(s) (0 shown) for object x` |
| 1 | メッセージ1件、`3 Miscompare(s) (1 shown) for object x` | 同じ |
| 2 | メッセージ2件、`3 Miscompare(s) (2 shown) for object x` | 同じ |
| 5 | メッセージ3件、`3 Miscompare(s) for object x` | 同じ |

どの比較も結果は3でした。2種類の変異はどちらも上限0の行を変えました。フィールドのメッセージについて公式版の判定を残すとメッセージが3件出て、まとめについて公式版の判定を残すと `(0 shown)` が付きませんでした。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0025 までの全件比較の結果は [PACK-SIZE](pack-size.ja.md#全件比較) にあります。

## 限界

- すべての不一致のメッセージを見るために上限を0にしていたコードは、修正モードでは1件も見られません。大きな上限にすれば、どちらのモードでもすべて出ます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "e22$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-e22compat 2020.3.2-e22fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=show_max_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/show_max_controls.sv | grep '^UT:'
done
```

0001 から 0025 までの全件比較の手順は [PACK-SIZE](pack-size.ja.md#再現方法) にあります。
