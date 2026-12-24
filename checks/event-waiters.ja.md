# M3 CORE EVENT-WAITERS — リセットしたイベントを待つプロセス

[English](event-waiters.md) · [パッチ 0094](../patches/0094-event-waiters.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.1.1.2.8 によれば、`uvm_event` の `reset` が `wait_trigger` と `wait_ptrigger` で待つプロセスを動かすのは、`wakeup` を指定したときだけです。
10.1.1.2.10 によれば、`get_num_waiters` はイベントを待つプロセスの数を返します。
UVM 2020.3.2 は、リセットのたびに SystemVerilog のイベントを取り替えます。
そのため、動かさなかったプロセスは永久に止まったままになり、待っている間も待ちの数は0になります（グループ L078）。

修正モードでは、[0094](../patches/0094-event-waiters.patch) により、SystemVerilog のイベントを取り替えないので、次のトリガーでこれらのプロセスが進みます。
イベントは `wait_on`、`wait_off`、トリガー待ちを別々に数え、`reset` と `trigger` は自分が進めた分だけを引きます。
`uvm_barrier::cancel` は、バリア自身の待ちの数を減らします。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_EVENT_WAITERS` を定義すると期待値と一致しました。

[`base_event_controls.sv`](base_event_controls.sv) では、`wait_trigger`、`wait_ptrigger`、`wait_on`（イベントがオンなら `wait_off`）で1つずつプロセスを待たせます。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版：待ちの数、戻ったもの | 修正モード：待ちの数、戻ったもの |
|---|---|---|
| オフのイベントで `reset` | 0、なし | 3、なし |
| 続けて `trigger` | 0、`wait_on` だけ | 0、3つすべて |
| オフのイベントで `reset(1)` | 0、トリガー待ちの2つ | 1、トリガー待ちの2つ |
| オンのイベントで `trigger` | 0、トリガー待ちの2つ | 1、トリガー待ちの2つ |
| オンのイベントで `reset` | 0、`wait_off` | 2、`wait_off` |
| 続けて `trigger` | 0、`wait_off` だけ | 0、3つすべて |
| オフのイベントで1つを止めて `cancel` し、`reset` | 0、なし | 2、なし |
| 続けて `trigger` | 0、`wait_on` だけ | 0、残った2つ |

同じ時刻にトリガーとリセットをした後の `wait_ptrigger` は、どちらのビルドでも次のトリガーまで待ちました。
`wakeup` なしのバリアのリセットで残ったプロセスは、修正モードでは次にしきい値へ達したときに進み、公式版では止まったままでした。
互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異は6つとも出力を変え、変わったのは1行から4行ずつでした。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ48行を出しました。公式版では5行が kirimasim と異なり、どれも待ったままのプロセスについての行です。

0001 から 0100 までの全件の結果は [CORE-SERVICE-BASE](core-service-base.ja.md#全件比較) にあります。

## 制限

- `cancel` からは、どのプロセスが終わったのかがわかりません。種類の違う待ちがあると、その後の `reset` や `trigger` の後の数に、取り消したプロセスが含まれることがあります。ほかの待ちがすべて進めば、この差はなくなります。

## 再現方法

ビルドは [CORE-SERVICE-BASE](core-service-base.ja.md#再現方法) のとおりに用意します。`base_event_controls.sv` の手順もそこにあります。
