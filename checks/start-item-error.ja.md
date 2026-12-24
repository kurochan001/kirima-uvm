# M3 SEQ START-ITEM-ERROR — start_item の引数の検査の重大度

[English](start-item-error.md) · [パッチ 0056](../patches/0056-start-item-argument-errors.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.2.6.2 によれば、`start_item` は、item が null のとき、シーケンスのとき、item のシーケンサーが見つからないときに、エラーメッセージを出してすぐ戻ります。
UVM 2020.3.2 は、この3つを fatal として報告します（グループ L018）。

修正モードでは、[0056](../patches/0056-start-item-argument-errors.patch) により、これらを `UVM_ERROR` で報告し、今までどおり戻ります。
メッセージの ID と文は変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_START_ITEM_ERROR` を定義すると期待値と一致しました。

[`seq_item_controls.sv`](seq_item_controls.sv) は、エラーと fatal のメッセージをすべて捕まえ、重大度と ID を記録します。
plusarg なしでは、シーケンスが null の item とシーケンスで `start_item` を呼びます。`+LONE` では、シーケンサーのないシーケンスが item で `start_item` を呼びます。
公式版と互換モードのビルドは同じ行を出しました。

| 呼び出し | 公式版 | 修正モード |
|---|---|---|
| null の item で `start_item` | fatal `NULLITM` | error `NULLITM` |
| シーケンスで `start_item` | fatal `SEQNOTITM` | error `SEQNOTITM` |
| シーケンサーなしで `start_item` | fatal `SEQ`、その後 `finish_item` で null の参照 | error `SEQ`。[FINISH-ITEM-CHECK](finish-item-check.ja.md) を参照 |

変更は3行の報告の関数で、互換モードのビルドは公式版の関数をコンパイルするので、元に戻した変更の役を果たします。
Verilator 5.054 も、4つの場面のすべてで公式版と修正モードのビルドについて kirimasim と同じ行を出し、公式版を同じ null の参照で止めました。

0001 から 0058 までの全件比較の結果は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) にあります。

## 制限

- これらの fatal でシミュレーションが止まることを当てにしていたテストは、エラーの後も続くようになります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "q58$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-8]-*.patch
done
for arg in +NONE +FINISH_NULL +FINISH_SEQ +LONE; do
  for lib in 2020.3.2 2020.3.2-q58compat 2020.3.2-q58fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top=seq_item_controls "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" checks/seq_item_controls.sv "$arg" | grep '^UT:'
  done
done
```

同じ手順で [FINISH-ITEM-CHECK](finish-item-check.ja.md) と [FINISH-ITEM-CALLS](finish-item-calls.ja.md) も確かめられます。`+NONE` はどの場面も選びません。
0001 から 0058 までの全件比較の手順は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) にあります。
