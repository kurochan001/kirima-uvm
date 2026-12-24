# M3 SEQ RESPONSE-DEPTH-CHECK — キューの応答の数より小さい応答キューの深さ

[English](response-depth-check.md) · [パッチ 0061](../patches/0061-response-depth-check.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.2.7.7 によれば、`set_response_queue_depth` は、新しい最大の深さがキューの応答の数より小さいときにエラーを出します。深さ -1 は、検査のない無制限のキューを表します。
UVM 2020.3.2 は深さを代入するだけです（グループ L041）。

修正モードでは、[0061](../patches/0061-response-depth-check.patch) により、`set_response_queue_depth` はこの場合を `UVM_ERROR` で報告します。
ID は、キューがあふれたときのエラーと同じく、シーケンスのフルネームです。その後、今までどおり深さを代入し、キューの応答はそのまま残します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗します。
`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_RESPONSE_DEPTH_CHECK` を定義すると期待どおりの行を出しますが、[ROOT-GUARD](root-guard.ja.md) の2件と同じく、期待するエラーをスイートが宣言していないので、失敗のままです。

[RESPONSE-REPORT-DEFAULT](response-report-default.ja.md) で説明した [`response_queue_controls.sv`](response_queue_controls.sv) は、続いて深さ8のシーケンスに応答を3つ渡し、深さを変えます。
公式版と互換モードのビルドは同じ行を出しました。

| 手順（キューに応答が3つ） | 公式版 | 修正モード |
|---|---|---|
| 深さ2 | エラーなし | エラー1 |
| 深さ3か4 | エラーなし | 同じ |
| 深さ -1 | エラーなし | 同じ |
| `clear_response_queue` の後に深さ0 | エラーなし | 同じ |

どちらのビルドでも、キューを空にするまで3つの応答はすべて残りました。
互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を2つ試し、どちらも捉えました。`<` を `<=` にすると深さ3と空のキューでの深さ0がエラーになり、-1 の除外をなくすと深さ -1 がエラーになりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- メッセージに専用の ID がないので、シーケンスのあふれのエラーに対する絞り込みがこのメッセージにも効きます。

## 再現方法

ビルドは [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) のとおりに用意します。

```sh
for lib in 2020.3.2 2020.3.2-v67compat 2020.3.2-v67fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=response_queue_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/response_queue_controls.sv | grep '^UT:'
done
```
