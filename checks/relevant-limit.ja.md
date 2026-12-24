# M3 READ RELEVANT-LIMIT — wait_for_relevant の回数の上限

[English](relevant-limit.md) · [パッチ 0107](../patches/0107-relevant-limit.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 15.3.2.21 によれば、`set_max_zero_time_wait_relevant_count` は、時刻が進まないまま `wait_for_relevant` を何回呼べるかを決め、これを超えるとエラーになります。
UVM 2020.3.2 は、時刻0を除き、時刻ごとの最初の呼び出しを数えません。
そのため、時刻0より後では、時刻0のときより1回多く呼べます（グループ I025）。

修正モードでは、[0107](../patches/0107-relevant-limit.patch) により、すべての呼び出しを数えます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_RELEVANT_LIMIT` を定義すると期待値と一致しました。

[`read_base_controls.sv`](read_base_controls.sv) では、relevant にならないシーケンスを始め、エラーまでの呼び出しを数えます。
公式版と互換モードのビルドは同じ行を出しました。

| 上限 | 時刻 | 公式版 | 修正モード |
|---|---|---|---|
| 3 | 0 | 4 | 4 |
| 3 | 0より後 | 5 | 4 |
| 1 | 0より後 | 3 | 2 |
| 10 | 0より後 | 12 | 11 |
| 0 | 0より後 | 2 | 1 |

3回目か4回目の呼び出しで時刻を進め、その後 relevant になるシーケンスは、どのビルドでもエラーになりませんでした。
互換モードのビルドが、元に戻した変更の役を果たします。
1回の呼び出しを2回と数える変異では、7行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0110 までの全件の結果は [PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) にあります。

## 再現方法

ビルドは [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) のとおりに用意します。`read_base_controls.sv` の手順もそこにあります。
