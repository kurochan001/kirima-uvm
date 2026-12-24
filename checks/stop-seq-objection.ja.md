# M3 SEQ STOP-SEQ-OBJECTION — 止めたシーケンスの自動のフェーズの異議

[English](stop-seq-objection.md) · [パッチ 0062](../patches/0062-stop-sequences-objection.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 15.3.2.14 によれば、`stop_sequences` はシーケンサー上のすべてのシーケンスと子のシーケンスを kill します。14.2.5.12 は、これが実質的に各シーケンスの `kill` を呼ぶと述べています。
`kill` はシーケンスの自動のフェーズの異議を下ろします。
UVM 2020.3.2 の `stop_sequences` は `kill_sequence` を呼びますが、これは異議を下ろさずにシーケンスを kill するので、異議が残る間フェーズが終われません（グループ L043）。

修正モードでは、[0062](../patches/0062-stop-sequences-objection.patch) により、`stop_sequences` は kill した各シーケンスの自動のフェーズの異議を、`kill` が同じ呼び出しの後にするのと同じく下ろします。
親の kill で一緒に kill した子は、自分の異議をすでに下ろしています。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_STOP_SEQ_OBJECTION` を定義すると期待値と一致しました。

[`stop_seq_objection_controls.sv`](stop_seq_objection_controls.sv) では、run フェーズを開始フェーズとするシーケンスが本体で待ち、止める前と後の各シーケンスの異議の数を出します。
フェーズが終われるよう、場面ごとに残った異議をテストが下ろします。公式版と互換モードのビルドは同じ行を出しました。

| 場面 | 公式版 | 修正モード |
|---|---|---|
| `stop_sequences`、シーケンス1つ | 1、その後1 | 1、その後0 |
| `stop_sequences`、親と子 | 1と1、その後1と0 | 1と1、その後0と0 |
| `stop_sequences`、自動の異議なし | 0、その後0 | 同じ |
| `kill`、シーケンス1つ | 1、その後0 | 同じ |

どの場面でもエラーはなく、止めた後に書き込んだシーケンスもありませんでした。互換モードのビルドが、元に戻した変更の役を果たします。
シーケンスが自動の異議を使うかを確かめずに下ろす変異を試し、捉えました。自動の異議のないシーケンスが0未満に下ろし、fatal の `OBJTN_ZERO` で実行が止まりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- `start` と同じタイムスロットのうちに、自動の異議を上げる前に止めたシーケンスは、上げていない異議を下ろします。公式版の `kill` も同じです。

## 再現方法

ビルドは [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) のとおりに用意します。

```sh
for lib in 2020.3.2 2020.3.2-v67compat 2020.3.2-v67fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=stop_seq_objection_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/stop_seq_objection_controls.sv | grep '^UT:'
done
```
