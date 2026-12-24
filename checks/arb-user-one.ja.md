# M3 SEQ ARB-USER-ONE — 候補が1つのときのユーザー調停

[English](arb-user-one.md) · [パッチ 0064](../patches/0064-user-arbitration-one-sequence.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 15.3.2.3 によれば、調停モードが `UVM_SEQ_ARB_USER` のとき、シーケンサーは調停のたびに `user_priority_arbitration` を呼びます。候補のシーケンスが1つでも呼びます。
UVM 2020.3.2 は、候補が1つならユーザー調停に進む前にそのシーケンスを返します（グループ L095）。

修正モードでは、[0064](../patches/0064-user-arbitration-one-sequence.patch) により、ユーザーモードでは候補が1つのときの早い戻りを飛ばすので、`user_priority_arbitration` が呼ばれ、その選択も候補が複数のときと同じく確かめます。
ほかのモードは変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ARB_USER_ONE` を定義すると期待値と一致しました。

[PUSH-SQR-DONE](push-sqr-done.ja.md) で説明した [`sequencer_flow_controls.sv`](sequencer_flow_controls.sv) では、シーケンサーが `user_priority_arbitration` を上書きして、呼ばれた回数と渡された候補の数を記録します。
各シーケンスは item を2つ送ります。公式版と互換モードのビルドは同じ行を出しました。

| 場面 | 公式版 | 修正モード |
|---|---|---|
| ユーザーモード、シーケンス1つ | 呼ばれない | 2回、どれも候補1 |
| ユーザーモード、シーケンス2つ | 3回、どれも候補2 | 4回。3回は候補2、最後は候補1 |
| FIFO モード、シーケンス1つ | 呼ばれない | 同じ |

どちらのビルドでも、ドライバーは同じ item を同じ順に受け取りました。互換モードのビルドが、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- 候補が1つの場合を想定していない上書きも、候補1つで呼ばれるようになります。

## 再現方法

ビルドは [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) のとおりに用意します。`sequencer_flow_controls.sv` の手順もそこにあります。
